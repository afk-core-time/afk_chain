import 'package:flutter/material.dart';
import 'services/node_bridge.dart';
import 'ui/wallet_screen.dart';
import 'ui/wellbeing_screen.dart';
void main() {
runApp(const AfkApp());
}
class AfkApp extends StatefulWidget {
const AfkApp({super.key});
@override
State createState() => _AfkAppState();
}
class _AfkAppState extends State {
final AfkNodeBridge _bridge = AfkNodeBridge();
late final String _walletAddress;
int _selectedIndex = 0;
@override
void initState() {
super.initState();
_walletAddress = _bridge.generateRustWalletAddress();
}
@override
Widget build(BuildContext context) {
final screens = [
WalletScreen(bridge: _bridge, walletAddress: _walletAddress),
WellbeingScreen(bridge: _bridge),
];
return MaterialApp(
title: 'AFK • TimeCoin (TIME)',
debugShowCheckedModeBanner: false,
theme: ThemeData(
colorSchemeSeed: Colors.teal,
useMaterial3: true,
brightness: Brightness.dark,
),
home: Scaffold(
appBar: AppBar(
title: const Text('AFK — Go AFK. Earn TIME.'),
),
body: screens[_selectedIndex],
bottomNavigationBar: NavigationBar(
selectedIndex: _selectedIndex,
onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
destinations: const [
NavigationDestination(
icon: Icon(Icons.account_balance_wallet_outlined),
selectedIcon: Icon(Icons.account_balance_wallet),
label: 'TIME Wallet',
),
NavigationDestination(
icon: Icon(Icons.self_improvement_outlined),
selectedIcon: Icon(Icons.self_improvement),
label: 'Digital Wellbeing',
),
],
),
),
);
}
}
