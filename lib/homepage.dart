import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'login.dart';
import 'settings_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final User? user = FirebaseAuth.instance.currentUser;
  String _searchQuery = "";

  // Контролери для полів вводу
  final TextEditingController _doctorController = TextEditingController(); // Спеціаліст
  final TextEditingController _diagnosisController = TextEditingController(); // Діагноз
  final TextEditingController _recommendationController = TextEditingController(); // Рекомендації
  DateTime _selectedDate = DateTime.now();

  // === 1. ЛОГІКА ЗБЕРЕЖЕННЯ У ФАЙЛ (Вимога ТЗ) ===
  Future<void> _saveToLocalFile(List<QueryDocumentSnapshot> docs) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/visits_backup.json');

      // Конвертуємо дані Firebase у звичайний список
      List<Map<String, dynamic>> data = docs.map((doc) {
        Map<String, dynamic> map = doc.data() as Map<String, dynamic>;
        map['id'] = doc.id; // Додаємо ID документа
        return map;
      }).toList();

      // Записуємо JSON
      await file.writeAsString(jsonEncode(data));
      // print("Файл збережено: ${file.path}"); // Для перевірки можна розкоментувати
    } catch (e) {
      print("Помилка запису файлу: $e");
    }
  }

  // === 2. ДІАЛОГ ДЛЯ СТВОРЕННЯ ТА РЕДАГУВАННЯ ===
  void _showVisitDialog({DocumentSnapshot? doc}) {
    // Якщо doc є — це редагування, заповнюємо поля старими даними
    if (doc != null) {
      _doctorController.text = doc['doctor'];
      _diagnosisController.text = doc['diagnosis'];
      _recommendationController.text = doc['recommendations'] ?? "";
      _selectedDate = DateTime.parse(doc['date']); // Парсимо дату з рядка
    } else {
      // Якщо doc немає — це новий запис, очищаємо поля
      _doctorController.clear();
      _diagnosisController.clear();
      _recommendationController.clear();
      _selectedDate = DateTime.now();
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder( // StatefulBuilder потрібен, щоб оновлювати дату всередині діалогу
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(doc == null ? "Новий запис" : "Редагування"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _doctorController,
                      decoration: InputDecoration(labelText: "Спеціаліст (напр. ЛОР)"),
                    ),
                    TextField(
                      controller: _diagnosisController,
                      decoration: InputDecoration(labelText: "Діагноз"),
                    ),
                    TextField(
                      controller: _recommendationController,
                      decoration: InputDecoration(labelText: "Рекомендації"),
                      maxLines: 3,
                    ),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, color: Colors.teal),
                        SizedBox(width: 10),
                        Text("Дата: ${_selectedDate.toString().substring(0, 16)}"),
                        Spacer(),
                        TextButton(
                          child: Text("Змінити"),
                          onPressed: () async {
                            DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              // Якщо вибрали дату, можна ще й час вибрати (опціонально)
                              setStateDialog(() => _selectedDate = picked);
                            }
                          },
                        )
                      ],
                    )
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text("Скасувати")),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  onPressed: () async {
                    if (_doctorController.text.isNotEmpty) {
                      Map<String, dynamic> data = {
                        'userId': user!.uid,
                        'doctor': _doctorController.text,
                        'diagnosis': _diagnosisController.text,
                        'recommendations': _recommendationController.text,
                        'date': _selectedDate.toIso8601String(), // Зберігаємо як рядок
                      };

                      if (doc == null) {
                        // Створюємо новий
                        await FirebaseFirestore.instance.collection('visits').add(data);
                      } else {
                        // Оновлюємо існуючий
                        await FirebaseFirestore.instance.collection('visits').doc(doc.id).update(data);
                      }
                      Navigator.pop(context);
                    }
                  },
                  child: Text("Зберегти"),
                )
              ],
            );
          }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.teal,
        title: Text("Журнал відвідувань"),
        actions: [

          IconButton(
            icon: Icon(Icons.settings),
            onPressed: () {

              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
          // ----------------------------------------


          IconButton(
            icon: Icon(Icons.exit_to_app),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Login()));
            },
          )
        ],
      ),
      body: Column(
        children: [
          // === 3. ПОШУК (Вимога ТЗ) ===
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              decoration: InputDecoration(
                labelText: "Пошук (лікар або діагноз)...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.toLowerCase();
                });
              },
            ),
          ),

          // === СПИСОК ЗАПИСІВ ===
          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance
                  .collection('visits')
                  .where('userId', isEqualTo: user?.uid) // Фільтр: тільки мої записи
                  .orderBy('date', descending: true) // Сортування: нові зверху
                  .snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.hasError) return Center(child: Text("Помилка: ${snapshot.error}"));
                if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

                // Зберігаємо у файл при кожній зміні даних
                if (snapshot.data!.docs.isNotEmpty) {
                  _saveToLocalFile(snapshot.data!.docs);
                }

                // Фільтрація пошуку на клієнті
                var docs = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String doctor = data['doctor'].toString().toLowerCase();
                  String diagnosis = data['diagnosis'].toString().toLowerCase();

                  return doctor.contains(_searchQuery) || diagnosis.contains(_searchQuery);
                }).toList();

                if (docs.isEmpty) {
                  return Center(child: Text("Записів не знайдено", style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var doc = docs[index];
                    var data = doc.data() as Map<String, dynamic>;

                    // Парсимо дату для красивого виводу
                    DateTime date = DateTime.parse(data['date']);
                    String formattedDate = "${date.day}.${date.month}.${date.year}";

                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      elevation: 3,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.teal.shade100,
                          child: Icon(Icons.medical_services, color: Colors.teal),
                        ),
                        title: Text(data['doctor'], style: TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Діагноз: ${data['diagnosis']}"),
                            Text("Реком.: ${data['recommendations']}", maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(formattedDate, style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Кнопка редагування
                            IconButton(
                              icon: Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showVisitDialog(doc: doc),
                            ),
                            // Кнопка видалення
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                // Підтвердження видалення
                                showDialog(context: context, builder: (ctx) => AlertDialog(
                                  title: Text("Видалити запис?"),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Ні")),
                                    TextButton(
                                      child: Text("Так"),
                                      onPressed: () {
                                        FirebaseFirestore.instance.collection('visits').doc(doc.id).delete();
                                        Navigator.pop(ctx);
                                      },
                                    )
                                  ],
                                ));
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal,
        child: Icon(Icons.add),
        onPressed: () => _showVisitDialog(), // Відкрити діалог для нового запису
      ),
    );
  }
}