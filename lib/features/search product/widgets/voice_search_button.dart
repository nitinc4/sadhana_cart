import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:permission_handler/permission_handler.dart';

/// Mic button that starts speech-to-text and updates [controller] with recognized text.
class VoiceSearchButton extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback? onResult;

  const VoiceSearchButton({
    super.key,
    required this.controller,
    this.onResult,
  });

  @override
  State<VoiceSearchButton> createState() => _VoiceSearchButtonState();
}

class _VoiceSearchButtonState extends State<VoiceSearchButton> {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    // Do not initialize automatically on start to avoid immediate "permission denied" popups
  }

  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        onError: (e) {
          if (!mounted) return;
          setState(() => _isListening = false);
        },
        onStatus: (s) {
          if (!mounted) return;
          if (s == 'done' || s == 'notListening') {
            setState(() => _isListening = false);
          }
        },
      );

      if (!mounted) return;
      setState(() => _initialized = available);
      
      if (!available && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition not available on this device.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _initialized = false);
    }
  }

  Future<void> _toggleListening() async {
    // Ensure initialized before listening
    if (!_initialized) {
      await _initSpeech();
      if (!_initialized) return;
    }

    // If currently listening, stop
    if (_isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }

    // Start listening
    if (mounted) setState(() => _isListening = true);
    try {
      await _speech.listen(
        onResult: _onSpeechResult,
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        localeId: 'en_IN',
        cancelOnError: false,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to start voice recognition.')),
        );
      }
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    final text = result.recognizedWords.trim();
    if (text.isEmpty) return;
    
    widget.controller.text = text;
    widget.controller.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );

    if (result.finalResult) {
      widget.onResult?.call();
    }
  }

  @override
  void dispose() {
    try {
      if (_isListening) _speech.stop();
    } catch (_) {}
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: _toggleListening,
      icon: _isListening
          ? const SizedBox(
              width: 24,
              height: 24,
              child: Loader(size: 18),
            )
          : const Icon(Icons.mic),
      tooltip: _isListening ? 'Listening…' : 'Voice search',
    );
  }
}
