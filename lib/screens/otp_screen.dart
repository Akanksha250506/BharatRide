import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/api_service.dart';
import '../utils/error_handler.dart';
import 'main_navigation.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.verificationId, required this.phoneNumber, this.resendToken});

  final String verificationId;
  final String phoneNumber;
  final int? resendToken;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  bool _loading = false;
  bool _resending = false;
  int _resendCooldown = 0;
  late String _verificationId;
  int? _resendToken;

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
    _resendToken = widget.resendToken;
  }

  @override
  void dispose() {
    for (final node in _focusNodes) {
      node.dispose();
    }
    for (final controller in _otpControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _resendOtp() async {
    if (_resending || _resendCooldown > 0) return;
    setState(() {
      _resending = true;
    });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: widget.phoneNumber,
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) {},
        verificationFailed: (FirebaseAuthException e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? 'Failed to resend OTP')),
          );
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _resendCooldown = 60;
          });
          _startResendCooldown();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('OTP resent successfully')),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          setState(() {
            _verificationId = verificationId;
          });
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to resend OTP: $e')),
      );
    } finally {
      setState(() {
        _resending = false;
      });
    }
  }

  void _startResendCooldown() {
    Future.doWhile(() async {
      if (_resendCooldown > 0) {
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) setState(() => _resendCooldown--);
        return true;
      }
      return false;
    });
  }

  Future<void> _verify() async {
    final code = _otpControllers.map((c) => c.text.trim()).join();
    // validate exactly 6 digits
    if (code.length != 6 || !RegExp(r'^\d{6}$').hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the 6-digit code')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: code,
      );

      // 1) Sign in with Firebase credential. If this fails, show error to user.
      await FirebaseAuth.instance.signInWithCredential(credential);

      // 2) Sync with backend if needed. Do NOT block the UI if this fails.
      try {
        // add a short timeout so a slow/unreachable backend doesn't block
        await ApiService().syncUser().timeout(const Duration(seconds: 5));
      } catch (syncError, stack) {
        // Log sync error for debugging, but don't show to user or block navigation.
        debugPrint('ApiService.syncUser() failed or timed out (non-fatal): $syncError');
        debugPrint('$stack');
        // Optionally you could schedule a retry or show a non-blocking banner later.
      }

      if (!mounted) return;

      // Proceed to main navigation regardless of sync result
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } on FirebaseAuthException catch (e) {
      // Only Firebase auth errors are shown to user
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? e.code)),
      );
    } catch (e) {
      // Other unexpected errors: log and show a friendly fallback message
      debugPrint('Unexpected error during OTP verify: $e');
      ErrorHandler.handleError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify OTP')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Verify OTP',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sent to ${widget.phoneNumber}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      return SizedBox(
                        width: 48,
                        child: TextField(
                          controller: _otpControllers[index],
                          focusNode: _focusNodes[index],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          decoration: InputDecoration(
                            counterText: '',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                          ),
                          onChanged: (value) {
                            if (value.isNotEmpty && index < 5) {
                              _focusNodes[index + 1].requestFocus();
                            }
                          },
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : _verify,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Verify & Continue'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: _resendCooldown > 0
                        ? Text('Resend OTP ($_resendCooldown s)')
                        : const Text('Resend OTP'),
                    onPressed: (_resending || _resendCooldown > 0) ? null : _resendOtp,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
