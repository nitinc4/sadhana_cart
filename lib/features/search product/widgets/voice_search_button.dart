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
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      // Explicitly check and request microphone permission
      var status = await Permission.microphone.status;
      if (status.isDenied) {
        status = await Permission.microphone.request();
      }

      if (status.isPermanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission is permanently denied. Please enable it in settings.')),
          );
        }
        return;
      }

      if (!status.isGranted) return;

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
    } catch (e) {
      if (!mounted) return;
      setState(() => _initialized = false);
    }
  }

  Future<void> _toggleListening() async {
    // If currently listening, stop
    if (_isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }

    // If not initialized, try to initialize again (this will also request permission)
    if (!_initialized) {
      await _initSpeech();
      if (!_initialized) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Voice input not available or permission denied.')),
          );
        }
        return;
      }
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
    // Update on partials too; if empty we avoid overwriting
    if (text.isEmpty) return;
    
    widget.controller.text = text;
    widget.controller.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );

    // Only submit the search if the result is final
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
    // If speech is not initialized or unavailable, disable the mic button
    return IconButton(
      onPressed: () async {
        if (!_initialized) {
          await _initSpeech();
          if (!_initialized && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Microphone permission not granted or voice not available.')),
            );
            return;
          }
        }
        await _toggleListening();
      },
      icon: _isListening
          ? const SizedBox(
              width: 24,
              height: 24,
              child: Loader(size: 18),
            )
          : const Icon(Icons.mic),
      tooltip: _isListening ? 'Listening…' : (_initialized ? 'Voice search' : 'Voice unavailable'),
    );
  }
}
