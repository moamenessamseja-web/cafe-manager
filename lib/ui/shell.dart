import 'dart:convert';

import 'package:flutter/material.dart';

import 'accounts_screen.dart';
import 'controller.dart';
import 'more_screen.dart';
import 'shortages_screen.dart';
import 'team_screen.dart';
import 'today_screen.dart';
import 'tokens.dart';
import 'widgets.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.controller});
  final AppController controller;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  int _accountsSub = 0;

  AppController get c => widget.controller;

  void _goTo(int tab, {int? sub}) => setState(() {
        _tab = tab;
        if (sub != null) _accountsSub = sub;
      });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final p = c.profile!;
        final accent = p.accentColor == null ? Tk.brand : Color(p.accentColor!);
        final fg = Tk.onColor(accent);
        const titles = ['اليوم', 'الحسابات', 'الفريق', 'النواقص', 'المزيد'];
        final pages = <Widget>[
          TodayScreen(controller: c, goTo: _goTo),
          AccountsScreen(key: ValueKey('acc$_accountsSub'), controller: c, initialTab: _accountsSub),
          TeamScreen(controller: c),
          ShortagesScreen(controller: c),
          MoreScreen(controller: c),
        ];
        return Scaffold(
          appBar: AppBar(
            backgroundColor: accent,
            foregroundColor: fg,
            titleSpacing: Tk.s16,
            title: Row(children: [
              if (p.logoBase64 != null) ...[
                ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.memory(base64Decode(p.logoBase64!), width: 32, height: 32, fit: BoxFit.cover)),
                const SizedBox(width: Tk.s8),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(p.name, style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                  Text(titles[_tab], style: TextStyle(color: fg, fontSize: 13)),
                ]),
              ),
            ]),
          ),
          body: SafeArea(top: false, child: pages[_tab]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'اليوم'),
              NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'الحسابات'),
              NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'الفريق'),
              NavigationDestination(icon: Icon(Icons.shopping_basket_outlined), selectedIcon: Icon(Icons.shopping_basket), label: 'النواقص'),
              NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'المزيد'),
            ],
          ),
        );
      },
    );
  }
}
