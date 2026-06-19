import 'dart:typed_data';

import 'package:checklist_application/tasks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinbox/flutter_spinbox.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'dart:convert'; // Required for jsonEncode and jsonDecode
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoteTaker',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const _MyHomePage(title: 'Note Taking App'),
    );
  }
}

class DialogueButton extends StatefulWidget {
  const DialogueButton({
    super.key,
    required this.icon,
    required this.title,
    required this.onTaskAdded, // Added callback parameter
  });

  final Icon icon;
  final String title;
  final Function(String, double) onTaskAdded; // Added callback definition

  @override
  State<StatefulWidget> createState() {
    return _DialogueButton();
  }
}

class _DialogueButton extends State<DialogueButton> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: widget.icon,
      color: Colors.white,
      iconSize: 32,
      onPressed: () {
        showDialog<String>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(widget.title),
              content: TextField(controller: _controller),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, 'Cancel');
                  },
                  child: const Text("Cancel"),
                ),
                TextButton(
                  onPressed: () {
                    widget.onTaskAdded(_controller.text, 0);
                    _controller.clear();
                    Navigator.pop(context, 'OK');
                  },
                  child: const Text("OK"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _MyHomePage extends StatefulWidget {
  const _MyHomePage({required this.title});

  final String title;

  @override
  State<_MyHomePage> createState() => MyHomePageState();
}

class MyHomePageState extends State<_MyHomePage> {
  final List<Tasks> tasks = <Tasks>[];

  int get currentIndex => tasks.length;

  // 1. SAVE TO DISK METHOD
  Future<void> saveToDisk() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    // Convert List<Tasks> into a List of JSON Maps, then encode to a single String
    List<String> jsonStringList = tasks
        .map((task) => jsonEncode(task.toJson()))
        .toList();

    await prefs.setStringList('user_checklist', jsonStringList);
  }

  // 2. LOAD FROM DISK METHOD
  Future<void> loadFromDisk() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String>? jsonStringList = prefs.getStringList('user_checklist');

    if (jsonStringList != null) {
      setState(() {
        // Clear current memory list and reconstruct from stored JSON strings
        tasks.clear();
        tasks.addAll(
          jsonStringList
              .map((item) => Tasks.fromJson(jsonDecode(item)))
              .toList(),
        );
      });
    }
  }

  void addToList(String text, double quantity) {
    setState(() {
      tasks.add(Tasks(text, quantity));
    });
    saveToDisk();
  }

  void removeFromList(int index) {
    setState(() {
      tasks.removeAt(index);
    });
    saveToDisk();
  }

  XFile sharedFile() {
    int count = 1;
    StringBuffer sBuffer = StringBuffer();
    for (var task in tasks) {
      sBuffer.writeln('$count. ${task.text}, Amt: ${task.quantity}');
      count++;
    }
    Uint8List bytes = Uint8List.fromList(sBuffer.toString().codeUnits);

    XFile file = XFile.fromData(
      bytes,
      name: 'checklist.txt',
      mimeType: 'text/plain',
    );

    return file;
  }

  Future<void> shareFiles(BuildContext context) async {
    // 1. Changed return type to Future<void> and added context
    final params = ShareParams(text: 'Checklist', files: [sharedFile()]);

    final result = await SharePlus.instance.share(params);

    // 2. Safely check if the widget is still mounted before showing UI elements
    if (!context.mounted) return;

    if (result.status == ShareResultStatus.success) {
      // 3. Directly display the success snackbar
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("File has been shared")));
    } else {
      // 4. Directly display the error snackbar
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Error in sharing file")));
    }
  }

  void editQuantity(int index, double newQuantity) {
    setState(() {
      tasks[index].quantity = newQuantity;
    });
    saveToDisk();
  }

  @override
  void initState() {
    super.initState();
    loadFromDisk(); // Automatically load data on launch
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          "Checklist",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 25,
          ),
          textAlign: TextAlign.start,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              shareFiles(context);
            },
            child: Icon(Icons.share, color: Colors.white),
          ),
          DialogueButton(
            icon: const Icon(Icons.add),
            title: 'Create a Task',
            onTaskAdded: addToList, // Passed the function down here
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: tasks.isEmpty
              ? const Center(
                  child: Text(
                    "No tasks yet! Click the '+' button to add one.",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 4.0,
                      ),
                      title: Row(
                        children: [
                          Text(
                            '${index + 1}. ',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              task.text,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),

                              maxLines: null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              onSubmitted: (String value) {
                                editQuantity(
                                  index,
                                  double.tryParse(value) ?? 1,
                                );
                              },
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 4,
                                ),

                                // This applies a clean, box border around the whole text field
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                          size: 20,
                        ),
                        onPressed: () => removeFromList(index),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
