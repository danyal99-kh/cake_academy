import 'package:flutter/material.dart';

import '../../core/widgets/state_views.dart';

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: LoadingView(message: 'در حال بارگذاری...'));
}
