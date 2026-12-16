import 'package:course_tracker/services/database_service.dart';
import 'package:flutter/material.dart';

import '../models/module.dart';

import 'package:uuid/uuid.dart';

class AddModuleScreen extends StatefulWidget {
  final String courseId;
  final Module? module;
  const AddModuleScreen({super.key, required this.courseId, this.module});
  @override
  State<AddModuleScreen> createState() => _AddModuleScreenState();
}

class _AddModuleScreenState extends State<AddModuleScreen> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _uuid = Uuid();
  final DatabaseService _db = DatabaseService();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.module != null) {
      _nameController.text = widget.module!.name;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: widget.module == null
            ? const Text("Dodaj moduł")
            : const Text("Edytuj moduł"),
      ),
      body: Form(
        key: _formKey,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: ("Nazwa Modułu")),
                validator: (value) {
                  if (value != null && value.trim().isEmpty) {
                    return "Podaj nazwę Modułu";
                  } else {
                    return null;
                  }
                },
              ),
              ElevatedButton(
                onPressed: () async {
                  var name = _nameController.text;

                  if (_formKey.currentState!.validate()) {
                    final order = await _db.getLastNumber(widget.courseId);
                    final newModule = Module(
                      id: widget.module?.id ?? _uuid.v4(),
                      name: name,
                      parentId: widget.module?.parentId ?? widget.courseId,
                      order: widget.module?.order ?? order,
                      isCompleted: widget.module?.isCompleted ?? false,
                    );
                    if (!context.mounted) return;
                    Navigator.pop(context, newModule);
                  }
                },
                child: Text("Zapisz"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
