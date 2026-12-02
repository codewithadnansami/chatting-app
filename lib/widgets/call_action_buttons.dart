import 'package:flutter/material.dart';

class CallActionButtons extends StatelessWidget {
  const CallActionButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(onPressed: () {}, icon: const Icon(Icons.mic_off)),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.call_end),
          color: Colors.red,
        ),
        IconButton(onPressed: () {}, icon: const Icon(Icons.videocam_off)),
      ],
    );
  }
}
