import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns technical errors into short, friendly messages for the user.
String friendlyErrorMessage(Object error) {
  final raw = error is AuthException ? error.message : error.toString();
  final text = raw.toLowerCase();

  if (text.contains('socketexception') ||
      text.contains('failed host lookup') ||
      text.contains('clientexception') ||
      text.contains('network is unreachable') ||
      text.contains('connection refused') ||
      text.contains('timed out')) {
    return 'No internet connection. Please check your network and try again.';
  }

  if (error is AuthException) {
    if (text.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (text.contains('email not confirmed')) {
      return 'Please verify your email first. Check your inbox for the confirmation link.';
    }
    if (text.contains('already registered') || text.contains('already been registered')) {
      return 'An account with this email already exists. Please log in instead.';
    }
    if (text.contains('error sending') || text.contains('address not authorized')) {
      // Usually the project is still using Supabase's default email
      // service, which only delivers to project team members.
      return 'We could not send the email right now. Please try again later or contact support.';
    }
    if (text.contains('rate limit') || error.statusCode == '429') {
      return 'Too many attempts. Please wait a few minutes and try again.';
    }
    if (text.contains('expired') || (text.contains('invalid') && text.contains('token'))) {
      return 'The code is invalid or has expired. Please request a new one.';
    }
    if (text.contains('different from the old password')) {
      return 'Your new password must be different from your old password.';
    }
    if (text.contains('password')) {
      return 'Password is too weak. Use at least 8 characters with letters and numbers.';
    }
    if (text.contains('database error saving new user')) {
      return 'We could not create your student profile. Please check your details and try again.';
    }
    return error.message;
  }

  if (error is PostgrestException) {
    return 'We could not save your changes. Please try again.';
  }

  return 'Something went wrong. Please try again.';
}
