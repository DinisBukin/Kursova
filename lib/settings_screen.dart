import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login.dart'; // Переконайся, що файл називається login.dart

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Логіка видалення акаунту
  Future<void> _deleteAccount(BuildContext context) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 1. Спочатку видаляємо всі записи візитів цього користувача з бази
      var snapshots = await FirebaseFirestore.instance
          .collection('visits')
          .where('userId', isEqualTo: user.uid)
          .get();

      for (var doc in snapshots.docs) {
        await doc.reference.delete();
      }

      // 2. Видаляємо дані про самого користувача (якщо такі є в колекції users)
      await FirebaseFirestore.instance.collection('users').doc(user.uid).delete();

      // 3. Видаляємо самого користувача з Authentication (найважливіше)
      await user.delete();

      // 4. Перекидаємо на екран входу
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const Login()),
              (route) => false // Видаляємо історію переходів
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Акаунт успішно видалено")),
      );

    } catch (e) {
      // Якщо видалення не вдалося (наприклад, давно не заходили)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Помилка: $e. Спробуйте вийти і зайти знову.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Налаштування"),
        backgroundColor: Colors.teal,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const ListTile(
              leading: Icon(Icons.person, color: Colors.teal, size: 40),
              title: Text("Профіль користувача"),
              subtitle: Text("Тут знаходяться налаштування вашого акаунту"),
            ),
            const Divider(),
            const Spacer(), // Притискаємо кнопку до низу екрана

            // Кнопка видалення акаунту (Вимога ТЗ)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red, // Червоний колір небезпеки
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.delete_forever),
                label: const Text("ВИДАЛИТИ ОБЛІКОВИЙ ЗАПИС", style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {
                  // Показуємо діалог підтвердження
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Ви впевнені?"),
                      content: const Text("Це видалить всі ваші дані назавжди. Цю дію неможливо відмінити."),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text("Ні, я передумав")
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx); // Закриваємо діалог
                            _deleteAccount(context); // Видаляємо
                          },
                          child: const Text("Так, видалити", style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}