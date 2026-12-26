import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/legacy.dart';

class HotKeyRecorder extends StatefulWidget {
  const HotKeyRecorder({
    super.key,
    this.initalHotKey,
    required this.onHotKeyRecorded,
  });

  final HotKey? initalHotKey;
  final ValueChanged<HotKey> onHotKeyRecorded;

  @override
  State<HotKeyRecorder> createState() => _HotKeyRecorderState();
}

class _HotKeyRecorderState extends State<HotKeyRecorder> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'HotKeyRecorder');
  HotKey? _hotKey;
  KeyEvent? _lastHandledEvent;
  final Set<PhysicalKeyboardKey> _recordedDownKeys = <PhysicalKeyboardKey>{};

  @override
  void initState() {
    if (widget.initalHotKey != null) {
      _hotKey = widget.initalHotKey!;
    }
    HardwareKeyboard.instance.addHandler(_handleHardwareKeyEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleHardwareKeyEvent);
    _focusNode.dispose();
    super.dispose();
  }

  bool _recordKeyEvent(KeyEvent keyEvent) {
    if (keyEvent is KeyUpEvent) {
      return _recordedDownKeys.remove(keyEvent.physicalKey);
    }
    if (keyEvent is KeyRepeatEvent) {
      return true;
    }
    if (keyEvent is! KeyDownEvent) {
      return false;
    }
    final physicalKeysPressed = HardwareKeyboard.instance.physicalKeysPressed;
    PhysicalKeyboardKey key = keyEvent.physicalKey;
    _recordedDownKeys.add(key);
    List<HotKeyModifier> modifiers = HotKeyModifier.values
        .where((e) => e.physicalKeys.any(physicalKeysPressed.contains))
        .toList();
    if (modifiers.isNotEmpty) {
      // Remove the key from the modifiers list if it is a modifier
      modifiers = modifiers
          .where((e) => !e.physicalKeys.contains(key)) // linewrap
          .toList();
    }
    _hotKey = HotKey(
      identifier: widget.initalHotKey?.identifier,
      key: key,
      modifiers: modifiers,
      scope: widget.initalHotKey?.scope ?? HotKeyScope.system,
    );
    widget.onHotKeyRecorded(_hotKey!);
    setState(() {});
    return true;
  }

  KeyEventResult _handleFocusKeyEvent(FocusNode node, KeyEvent keyEvent) {
    _lastHandledEvent = keyEvent;
    return _recordKeyEvent(keyEvent)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  bool _handleHardwareKeyEvent(KeyEvent keyEvent) {
    if (identical(keyEvent, _lastHandledEvent)) {
      _lastHandledEvent = null;
      return true;
    }
    return _recordKeyEvent(keyEvent);
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = _hotKey == null
        ? Container()
        : HotKeyVirtualView(hotKey: _hotKey!);
    // Autofocus so keys like Space and Modifier+Space are intercepted here
    // before Flutter's FocusManager / ActivateIntent routes them to a focused
    // button in the surrounding dialog.
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleFocusKeyEvent,
      child: child,
    );
  }
}
