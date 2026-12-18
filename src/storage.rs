pub const EMBEDDED_GENESIS_JSON: &str = include_str!("../genesis.json");

use crate::block::Block;
use crate::consensus::MONTHLY_EPOCHS;
use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::io::Cursor;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct QuickSyncSnapshot {
    pub epoch: u64,
    pub balances_micro: HashMap<String, u64>,
    pub state_hash: String,
}

impl QuickSyncSnapshot {
    pub fn create(epoch: u64, balances: HashMap<String, u64>) -> Self {
        let mut keys: Vec<&String> = balances.keys().collect();
        keys.sort();
        let mut hasher = Sha256::new();
        hasher.update(epoch.to_le_bytes());
        for k in keys {
            hasher.update(k.as_bytes());
            hasher.update(balances[k].to_le_bytes());
        }
        Self {
            epoch,
            balances_micro: balances,
            state_hash: hex::encode(hasher.finalize()),
        }
    }

    pub fn verify(&self) -> bool {
        let check = Self::create(self.epoch, self.balances_micro.clone());
        self.state_hash == check.state_hash
    }
}

pub struct ChainStorage {
    conn: Connection,
    ram_buffer: Vec<Block>,
    flush_threshold: usize,
    pub balances: HashMap<String, u64>,
}

impl ChainStorage {
    pub fn new(db_path: &str, flush_threshold: usize) -> Result<Self, String> {
        let conn = Connection::open(db_path).map_err(|e| e.to_string())?;
        conn.execute(
            "CREATE TABLE IF NOT EXISTS compressed_blocks (
                epoch INTEGER PRIMARY KEY,
                block_hash TEXT NOT NULL,
                zstd_payload BLOB NOT NULL
            )",
            [],
        )
        .map_err(|e| e.to_string())?;

        conn.execute(
            "CREATE TABLE IF NOT EXISTS snapshots (
                epoch INTEGER PRIMARY KEY,
                state_hash TEXT NOT NULL,
                zstd_balances BLOB NOT NULL
            )",
            [],
        )
        .map_err(|e| e.to_string())?;

        Ok(Self {
            conn,
            ram_buffer: Vec::new(),
            flush_threshold,
            balances: HashMap::new(),
        })
    }

    /// Puffert Blöcke im RAM und schreibt erst gebündelt (schont Smartphone-Flash & Akku)
    pub fn push_block(
        &mut self,
        block: Block,
        battery_percent: u8,
        is_charging: bool,
    ) -> Result<bool, String> {
        block.validate().map_err(|e| e.to_string())?;
        let epoch = block.epoch;
        self.ram_buffer.push(block);

        // Akku-Schutzschalter (Kapitel 12.11): Unter 15 % nicht auf Flash schreiben, außer beim Laden
        let battery_ok = battery_percent >= 15 || is_charging;
        let should_flush = self.ram_buffer.len() >= self.flush_threshold
            || (epoch > 0 && epoch % MONTHLY_EPOCHS == 0);

        if battery_ok && should_flush {
            self.flush_to_disk()?;
            return Ok(true);
        }
        Ok(false)
    }

    pub fn flush_to_disk(&mut self) -> Result<usize, String> {
        if self.ram_buffer.is_empty() {
            return Ok(0);
        }
        let count = self.ram_buffer.len();
        let tx = self.conn.transaction().map_err(|e| e.to_string())?;

        for block in self.ram_buffer.drain(..) {
            let json_bytes = serde_json::to_vec(&block).map_err(|e| e.to_string())?;
            let compressed =
                zstd::stream::encode_all(Cursor::new(json_bytes), 3).map_err(|e| e.to_string())?;

            tx.execute(
                "INSERT OR REPLACE INTO compressed_blocks (epoch, block_hash, zstd_payload) VALUES (?1, ?2, ?3)",
                params![block.epoch, block.hash, compressed],
            )
            .map_err(|e| e.to_string())?;

            if block.epoch > 0 && block.epoch % MONTHLY_EPOCHS == 0 {
                let snap = QuickSyncSnapshot::create(block.epoch, self.balances.clone());
                let snap_bytes = serde_json::to_vec(&snap.balances_micro).map_err(|e| e.to_string())?;
                let snap_zstd = zstd::stream::encode_all(Cursor::new(snap_bytes), 3)
                    .map_err(|e| e.to_string())?;
                tx.execute(
                    "INSERT OR REPLACE INTO snapshots (epoch, state_hash, zstd_balances) VALUES (?1, ?2, ?3)",
                    params![snap.epoch, snap.state_hash, snap_zstd],
                )
                .map_err(|e| e.to_string())?;
            }
        }

        tx.commit().map_err(|e| e.to_string())?;
        Ok(count)
    }

    pub fn load_block(&self, epoch: u64) -> Result<Option<Block>, String> {
        let mut stmt = self
            .conn
            .prepare("SELECT zstd_payload FROM compressed_blocks WHERE epoch = ?1")
            .map_err(|e| e.to_string())?;
        let mut rows = stmt.query(params![epoch]).map_err(|e| e.to_string())?;
        if let Some(row) = rows.next().map_err(|e| e.to_string())? {
            let compressed: Vec<u8> = row.get(0).map_err(|e| e.to_string())?;
            let decompressed =
                zstd::stream::decode_all(Cursor::new(compressed)).map_err(|e| e.to_string())?;
            let block: Block = serde_json::from_slice(&decompressed).map_err(|e| e.to_string())?;
            Ok(Some(block))
        } else {
            Ok(None)
        }
    }

    pub fn buffered_count(&self) -> usize {
        self.ram_buffer.len()
    }
}
