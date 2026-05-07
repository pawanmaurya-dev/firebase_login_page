import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OtpVerificationPage extends StatefulWidget {
  const OtpVerificationPage({super.key});

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _verificationId = "";
  bool _isLoadingSend = false;
  bool _isLoadingVerify = false;
  bool _otpSent = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoadingSend = true);

    final phone = _phoneController.text.trim();
    final fullPhone = phone.startsWith('+') ? phone : '+91$phone';

    await _auth.verifyPhoneNumber(
      phoneNumber: fullPhone,

      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
        setState(() => _isLoadingSend = false);
        _showSnack("Auto Verification Success ✅");
      },

      verificationFailed: (FirebaseAuthException e) {
        setState(() => _isLoadingSend = false);
        _showSnack(e.message ?? "Verification Failed", isError: true);
      },

      codeSent: (String verId, int? resendToken) {
        _verificationId = verId;
        setState(() {
          _isLoadingSend = false;
          _otpSent = true;
        });
        _showSnack("OTP Sent Successfully 📲");
      },

      codeAutoRetrievalTimeout: (String verId) {
        _verificationId = verId;
      },
    );
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.trim().length != 6) {
      _showSnack("Please enter a valid 6-digit OTP", isError: true);
      return;
    }

    setState(() => _isLoadingVerify = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: _otpController.text.trim(),
      );

      await _auth.signInWithCredential(credential);
      _showSnack("Login Successful 🎉");
    } on FirebaseAuthException catch (e) {
      _showSnack(e.message ?? "OTP Verification Failed", isError: true);
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      setState(() => _isLoadingVerify = false);
    }
  }

  void _resetState() {
    setState(() {
      _otpSent = false;
      _verificationId = "";
      _otpController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Phone Verification"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),

              const Icon(
                Icons.phone_android,
                size: 72,
                color: Colors.deepPurple,
              ),
              const SizedBox(height: 16),

              const Text(
                "OTP Verification",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                "Enter your phone number to receive a one-time password",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 40),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                enabled: !_otpSent,
                maxLength: 13,
                decoration: InputDecoration(
                  labelText: "Phone Number",
                  hintText: "e.g. 9884849868 or +919884849868",
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  counterText: "",
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Phone number is required";
                  }
                  final digits = value.replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 10) {
                    return "Enter a valid phone number";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              if (!_otpSent)
                ElevatedButton.icon(
                  onPressed: _isLoadingSend ? null : _sendOtp,
                  icon: _isLoadingSend
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(_isLoadingSend ? "Sending..." : "Send OTP"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                ),

              if (_otpSent) ...[
                const Divider(height: 40),

                Text(
                  "OTP sent to ${_phoneController.text.trim()}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 11,
                  ),
                  decoration: InputDecoration(
                    labelText: "Enter OTP",
                    hintText: "------",
                    counterText: "",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                ElevatedButton.icon(
                  onPressed: _isLoadingVerify ? null : _verifyOtp,
                  icon: _isLoadingVerify
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.verified_user),
                  label: Text(_isLoadingVerify ? "Verifying..." : "Verify OTP"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: _resetState,
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text("Change Number"),
                    ),
                    const Text("|", style: TextStyle(color: Colors.grey)),
                    TextButton.icon(
                      onPressed: _isLoadingSend ? null : _sendOtp,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text("Resend OTP"),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
