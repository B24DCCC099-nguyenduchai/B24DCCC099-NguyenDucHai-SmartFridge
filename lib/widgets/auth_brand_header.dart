import 'package:flutter/material.dart';

class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.kitchen_rounded,
            size: 38,
            color: Color(0xFFBDE4F0),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'SmartFridge',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Có gì trong tủ, nấu gì hôm nay?',
          style: TextStyle(color: Colors.grey.shade700),
        ),
      ],
    );
  }
}
