import 'dart:math';
import 'package:bamboozle/dashboard/dashboard_view.dart';
import 'package:bamboozle/memory%20grid/memory_grid_view.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const BamboozleApp());
}

class BamboozleApp extends StatelessWidget {
  const BamboozleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bamboozle!',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.green[50],
      ),
      home: const DashboardScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
