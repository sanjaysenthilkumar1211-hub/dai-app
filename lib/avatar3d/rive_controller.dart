import 'package:flutter/foundation.dart';
// ignore: implementation_imports
import 'package:rive/rive.dart' hide PaintingStyle, Animation;

import 'character_state_mapper.dart';

/// Wraps [RiveWidgetController] and provides convenient accessors to
/// the `daiValue` and `emotionValue` state-machine numeric inputs.
///
/// Rive 0.14 deprecates SM inputs in favour of Data Binding, but
/// direct inputs still work for state-machine-driven .riv files.
class RiveCharacterController {
  RiveWidgetController? _widgetCtrl;
  NumberInput? _daiInput;
  NumberInput? _emotionInput;

  /// Whether the controller has been successfully attached.
  bool get isAttached => _widgetCtrl != null;

  /// Access the underlying controller for passing to [RiveWidget].
  RiveWidgetController? get widgetController => _widgetCtrl;

  /// Current DAI value being fed into Rive.
  double get currentDai => _daiInput?.value ?? 0;

  /// Current emotion value being fed into Rive.
  double get currentEmotion => _emotionInput?.value ?? 0;

  // ── Lifecycle ─────────────────────────────────────────────────

  /// Attach to a [RiveWidgetController] after it has been loaded.
  ///
  /// Returns `true` if the expected state-machine inputs were found.
  bool attach(RiveWidgetController controller) {
    _widgetCtrl = controller;

    try {
      // ignore: deprecated_member_use
      _daiInput =
          controller.stateMachine.number(CharacterStateMapper.daiInputName);
      // ignore: deprecated_member_use
      _emotionInput =
          controller.stateMachine.number(CharacterStateMapper.emotionInputName);
    } catch (e) {
      debugPrint('[RiveCharacterController] Could not find SM inputs: $e');
    }

    if (_daiInput == null) {
      debugPrint(
        '[RiveCharacterController] Numeric input '
        '"${CharacterStateMapper.daiInputName}" not found.',
      );
    }
    if (_emotionInput == null) {
      debugPrint(
        '[RiveCharacterController] Numeric input '
        '"${CharacterStateMapper.emotionInputName}" not found.',
      );
    }

    return _daiInput != null;
  }

  /// Detach and clean up.
  void dispose() {
    _widgetCtrl = null;
    _daiInput = null;
    _emotionInput = null;
  }

  // ── Input Setters ─────────────────────────────────────────────

  /// Set the cognitive-load / DAI value (0–100).
  void setDai(double value) {
    _daiInput?.value = value.clamp(0, 100);
  }

  /// Set the emotion overlay value (0–4).
  void setEmotion(double value) {
    _emotionInput?.value = value.clamp(0, 4);
  }
}
