import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ErrorHandler {
  static void showSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  static void handleError(BuildContext context, Object error) {
    final auth = FirebaseAuth.instance;
    if (error is SocketException) {
      showSnackbar(context, 'No internet connection.');
      return;
    }
    final message = error.toString();
    if (message.contains('Unauthorized')) {
      auth.signOut();
      showSnackbar(context, 'Session expired. Please login again.');
      return;
    }
    if (message.contains('Server error')) {
      showSnackbar(context, 'Server error. Please try again later.');
      return;
    }
    showSnackbar(context, 'Something went wrong.');
  }
}

