import 'dart:async';

import 'package:flutter/material.dart';

import '../design_system/lavendays.dart';

void showLavendaysErrorToast(BuildContext context, String message) {
  context.findAncestorStateOfType<_LavendaysErrorToastHostState>()?.show(
    message,
  );
}

class LavendaysErrorToastHost extends StatefulWidget {
  const LavendaysErrorToastHost({super.key, required this.child});

  final Widget child;

  @override
  State<LavendaysErrorToastHost> createState() =>
      _LavendaysErrorToastHostState();
}

class _LavendaysErrorToastHostState extends State<LavendaysErrorToastHost> {
  Timer? _dismissTimer;
  String? _message;

  void show(String message) {
    _dismissTimer?.cancel();
    setState(() => _message = message);
    _dismissTimer = Timer(
      const Duration(seconds: 5),
      () => setState(() => _message = null),
    );
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (message != null)
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: IgnorePointer(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Lavendays.space5,
                    Lavendays.space3,
                    Lavendays.space5,
                    0,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Material(
                      color: Lavendays.errorSurface,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(Lavendays.radiusMd),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(Lavendays.space3),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Lavendays.errorInk,
                            ),
                            const SizedBox(width: Lavendays.space3),
                            Expanded(
                              child: Text(
                                message,
                                style: Lavendays.body.copyWith(
                                  color: Lavendays.errorInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
