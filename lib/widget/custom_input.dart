import 'package:flutter/material.dart';

class CustomInput extends StatefulWidget {
  final String hint;
  final IconData icon;
  final bool isPassword;
  final TextEditingController? controller;
  final TextInputType? keyboardType;

  const CustomInput({
    super.key,
    required this.hint, 
    required this.icon, 
    this.isPassword = false,
    this.controller,
    this.keyboardType,
  });

  @override
  State<CustomInput> createState() => _CustomInputState();
}

class _CustomInputState extends State<CustomInput> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      obscureText: _obscureText,
      // Teks yang diketik oleh user dipastikan berwarna gelap kontras
      style: const TextStyle(color: Colors.black87), 
      decoration: InputDecoration(
        hintText: widget.hint,
        // FIX: Memaksa teks petunjuk (hint) berwarna abu-abu gelap agar terlihat di atas box putih
        hintStyle: const TextStyle(color: Colors.black38, fontSize: 15),
        // Menyesuaikan warna ikon prefix agar lebih tegas di atas warna putih
        prefixIcon: Icon(widget.icon, color: Colors.black45),
        suffixIcon: widget.isPassword
            ? IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.black45,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.9),
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}