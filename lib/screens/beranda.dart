import 'package:flutter/material.dart';

import '../widgets/left_drawer.dart';
import 'landing_page.dart';

class Beranda extends StatelessWidget {
  const Beranda({super.key});

  @override
  Widget build(BuildContext context) => LandingPage(drawer: LeftDrawer());
}
