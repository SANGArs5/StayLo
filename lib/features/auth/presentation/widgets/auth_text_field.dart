import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Clean modern input field designed to match the StayLo Auth screens:
/// - Soft rounded container with subtle border & background
/// - Natural text padding when no prefix icon is provided
/// - Clean suffix widget (such as the eye toggle after Password letters)
/// - Focus highlight with StayLo primary cyan blue
class AuthTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? initialValue;
  final ValueChanged<String>? onChanged;

  const AuthTextField({
    super.key,
    this.controller,
    required this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.initialValue,
    this.onChanged,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasPrefix = widget.prefixIcon != null;
    final hasSuffix = widget.suffixIcon != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 52,
      decoration: BoxDecoration(
        color: _isFocused ? Colors.white : AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: _isFocused ? AppColors.primary : AppColors.inputBorder,
          width: _isFocused ? 1.5 : 1.0,
        ),
        boxShadow: _isFocused
            ? [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Center(
        child: TextFormField(
          controller: widget.controller,
          initialValue: widget.initialValue,
          focusNode: _focusNode,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          onChanged: widget.onChanged,
          style: const TextStyle(
            fontSize: 15.0,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w400,
              color: AppColors.placeholderText,
            ),
            prefixIcon: hasPrefix
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14.0),
                    child: widget.prefixIcon,
                  )
                : null,
            prefixIconConstraints: hasPrefix
                ? const BoxConstraints(
                    minWidth: 44,
                    minHeight: 24,
                  )
                : null,
            suffixIcon: hasSuffix
                ? Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: widget.suffixIcon,
                  )
                : null,
            suffixIconConstraints: hasSuffix
                ? const BoxConstraints(
                    minWidth: 44,
                    minHeight: 24,
                  )
                : null,
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.only(
              left: hasPrefix ? 0.0 : 16.0,
              right: hasSuffix ? 0.0 : 16.0,
              top: 14.0,
              bottom: 14.0,
            ),
          ),
        ),
      ),
    );
  }
}
