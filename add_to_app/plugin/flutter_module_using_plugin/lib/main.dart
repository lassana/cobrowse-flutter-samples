// Copyright 2019 The Flutter team. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

import 'cell.dart';

/// A channel that handles Cobrowse-related messages.
MethodChannel _cobrowseChannel = const MethodChannel(
  'dev.flutter.example/cobrowse',
);

/// The entrypoint for the flutter module.
void main() {
  // This call ensures the Flutter binding has been set up before creating the
  // MethodChannel-based model.
  WidgetsFlutterBinding.ensureInitialized();

  _cobrowseChannel.setMethodCallHandler(_handleCobrowseMessage);

  final model = CounterModel();

  runApp(ChangeNotifierProvider.value(value: model, child: const MyApp()));
}

Future<dynamic> _handleCobrowseMessage(MethodCall call) async {
  if (call.method == 'ios_simulateTouch') {
    // Build a touch event and simulate it within the Flutter environment
    _AgentTouchEvent touch = _AgentTouchEvent._build(
      call.arguments as Map,
    );
    touch._simulateTouch();
  }
}

/// This is on alternate entrypoint for this module to display Flutter UI in
/// a (multi-)view integration scenario.
// This is unfortunately in this file due to
// https://github.com/flutter/flutter/issues/72630.
void showCell() {
  runApp(const Cell());
}

/// A simple model that uses a [MethodChannel] as the source of truth for the
/// state of a counter.
///
/// Rather than storing app state data within the Flutter module itself (where
/// the native portions of the app can't access it), this module passes messages
/// back to the containing app whenever it needs to increment or retrieve the
/// value of the counter.
class CounterModel extends ChangeNotifier {
  CounterModel() {
    _channel.setMethodCallHandler(_handleMessage);
    _channel.invokeMethod<void>('requestCounter');
  }

  final _channel = const MethodChannel('dev.flutter.example/counter');

  int _count = 0;

  int get count => _count;

  void increment() {
    _channel.invokeMethod<void>('incrementCounter');
  }

  Future<dynamic> _handleMessage(MethodCall call) async {
    if (call.method == 'reportCounter') {
      _count = call.arguments as int;
      notifyListeners();
    }
  }
}

/// The "app" displayed by this module.
///
/// It offers two routes, one suitable for displaying as a full screen and
/// another designed to be part of a larger UI.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Module Title',
      theme: ThemeData.light(),
      routes: {
        '/': (context) => const FullScreenView(),
        '/mini': (context) => const Contents(),
      },
    );
  }
}

/// Wraps [Contents] in a Material [Scaffold] so it looks correct when displayed
/// full-screen.
class FullScreenView extends StatelessWidget {
  const FullScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Full-screen Flutter with plugin')),
      body: const Contents(showExit: true),
    );
  }
}

/// The actual content displayed by the module.
///
/// This widget displays info about the state of a counter and how much room (in
/// logical pixels) it's been given. It also offers buttons to increment the
/// counter, opening the Flutter documentation via the url_launcher plugin, and
/// (optionally) close the Flutter view.
class Contents extends StatelessWidget {
  final bool showExit;

  const Contents({super.key, this.showExit = false});

  @override
  Widget build(BuildContext context) {
    final mediaInfo = MediaQuery.of(context);

    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          ),
          const Positioned.fill(
            child: Opacity(
              opacity: .25,
              child: FittedBox(fit: BoxFit.cover, child: FlutterLogo()),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Window is ${mediaInfo.size.width.toStringAsFixed(1)} x '
                  '${mediaInfo.size.height.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Consumer<CounterModel>(
                  builder: (context, model, child) {
                    return Text(
                      'Taps: ${model.count}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    );
                  },
                ),
                const SizedBox(height: 16),
                Consumer<CounterModel>(
                  builder: (context, model, child) {
                    return ElevatedButton(
                      onPressed: () => model.increment(),
                      child: const Text('Tap me!'),
                    );
                  },
                ),
                ElevatedButton(
                  onPressed: () async {
                    // Use the url_launcher plugin to open the Flutter docs in
                    // a browser.
                    final url = Uri.parse('https://flutter.dev/docs');
                    if (await launcher.canLaunchUrl(url)) {
                      await launcher.launchUrl(url);
                    }
                  },
                  child: const Text('Open Flutter Docs'),
                ),
                if (showExit) ...[
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => SystemNavigator.pop(),
                    child: const Text('Exit this screen'),
                  ),
                ],
                TextField(
                  controller: TextEditingController(text: "Lorem Inpum"),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 8.0),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Base class for all agent events.
abstract class _AgentEvent {}

/// Represents a remote touch event coming from the agent dashboard.
class _AgentTouchEvent extends _AgentEvent {
  final String id;
  final String state;
  final Offset position;
  final Offset owner;
  final DateTime timestamp;

  _AgentTouchEvent._({
    required this.id,
    required this.state,
    required this.position,
    required this.owner,
    required this.timestamp,
  });

  static _AgentTouchEvent _build(Map event) {
    _AgentTouchEvent rvalue = _AgentTouchEvent._(
      id: event['id'] as String,
      state: event['state'] as String,
      position: Offset(
        event['positionX'] as double,
        event['positionY'] as double,
      ),
      owner: Offset(
        event['ownerX'] as double,
        event['ownerY'] as double,
      ),
      timestamp: DateTime.parse(event['timestamp'] as String),
    );
    return rvalue;
  }

  bool get isStart => state.toLowerCase() == 'touchstart';
  bool get isMove => state.toLowerCase() == 'touchmove';
  bool get isEnd => state.toLowerCase() == 'touchend';
}

extension _AgentTouchEventExtensions on _AgentTouchEvent {
  // Simulates a user touch within the active Flutter view.
  void _simulateTouch() {
    if (isMove && _AgentTouchGlobalState().lastEvent is PointerMoveEvent) {
      // Ignore touchmove events until touchdown is performed
      return;
    }

    double tapX = position.dx - owner.dx;
    double tapY = position.dy - owner.dy;

    PointerEvent event;
    if (isMove) {
      event = PointerMoveEvent(
        pointer: 1,
        position: Offset(tapX, tapX),
      );
    } else if (isStart) {
      event = PointerDownEvent(
        pointer: 1,
        position: Offset(tapX, tapY),
      );
    } else if (isEnd) {
      event = PointerUpEvent(
        pointer: 1,
        position: Offset(tapX, tapY),
      );
    } else {
      // Unexpected touch event, ignoring
      return;
    }

    _AgentTouchGlobalState().lastEvent = event;
    GestureBinding.instance.handlePointerEvent(event);
  }
}

/// Keeps track of the last touch event simulated by the SDK.
class _AgentTouchGlobalState {
  // Singleton instance.
  static final _AgentTouchGlobalState _instance =
      _AgentTouchGlobalState._internal();

  factory _AgentTouchGlobalState() {
    return _instance;
  }

  _AgentTouchGlobalState._internal();

  PointerEvent? lastEvent;
}
