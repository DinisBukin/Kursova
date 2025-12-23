import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'homepage.dart'; // Посилання на головний екран

class Registration extends StatefulWidget {
  const Registration({super.key});
  @override
  _RegistrationState createState() => _RegistrationState();
}

class _RegistrationState extends State<Registration> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Реєстрація")),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextFormField(
                controller: _name,
                validator: (v) => v!.isEmpty ? "Ім’я обов’язкове" : null,
                decoration: const InputDecoration(labelText: 'Ім’я', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                validator: (v) => v!.isEmpty ? "Пошта обов’язкова" : null,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: true,
                validator: (v) => v!.length < 6 ? "Мінімум 6 символів" : null,
                decoration: InputDecoration(labelText: 'Пароль', border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                child: const Text("Зареєструватися"),
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    try {
                      UserCredential uc = await FirebaseAuth.instance.createUserWithEmailAndPassword(
                        email: _email.text.trim(),
                        password: _password.text.trim(),
                      );
                      await FirebaseFirestore.instance.collection('users').doc(uc.user!.uid).set({
                        'name': _name.text,
                        'email': _email.text,
                      });
                      // Перехід на головну
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const HomePage()),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Помилка: $e")));
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}