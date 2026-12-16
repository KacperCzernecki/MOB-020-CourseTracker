import 'package:flutter/material.dart';

import "../models/course.dart";
import "../models/module.dart";
import '../services/database_service.dart';
import 'add_module_screen.dart';
import 'add_course_screen.dart';

class CourseDetailsScreen extends StatefulWidget {
  final Course course;
  final ValueChanged<Course> onCourseUpdate;
  const CourseDetailsScreen({
    super.key,
    required this.course,
    required this.onCourseUpdate,
  });
  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  final DatabaseService _db = DatabaseService();
  List<Module> _modules = [];
  bool _isLoading = true;
  String? _errorMessage;
  late Course _course;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadModules();
    _course = widget.course;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadModules() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final modules = await _db.getModules(widget.course.id);

      if (!mounted) return;

      setState(() {
        _modules = modules;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
      });
    }
    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
  }

  List<Module> _getFilteredModules() {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _modules.where(
      (module) => module.name.toLowerCase().contains(query),
    );
    return filtered.toList();
  }

  Future<void> _addModule() async {
    try {
      final module = await Navigator.push<Module>(
        context,
        MaterialPageRoute(
          builder: (context) => AddModuleScreen(courseId: widget.course.id),
        ),
      );
      if (!mounted) return;
      if (module != null) {
        await _db.insertModule(module);
        await _loadModules();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Nie udało się dodać modułu. Spróbuj ponownie",
            style: TextStyle(color: Colors.red),
          ),
        ),
      );
    }
  }

  Future<void> _editModule(Module module) async {
    try {
      final updatedModule = await Navigator.push<Module>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              AddModuleScreen(courseId: widget.course.id, module: module),
        ),
      );
      if (!mounted) return;
      if (updatedModule != null) {
        final updated = await _db.updateModule(
          updatedModule.id,
          updatedModule.isCompleted,
          updatedModule.name,
        );
        await _loadModules();
        if (updated == 0) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Nie udało się zaktualizować modułu.",
                style: TextStyle(color: Colors.red),
              ),
            ),
          );
          return;
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Wystąpił błąd podczas aktualizacji modułu.",
            style: TextStyle(color: Colors.red),
          ),
        ),
      );
    }
  }

  Future<void> _editCourse() async {
    final course = await Navigator.push<Course>(
      context,
      MaterialPageRoute(
        builder: (context) => AddCourseScreen(course: widget.course),
      ),
    );
    if (!mounted) return;
    if (course != null) {
      try {
        final updated = await _db.updateCourse(course);
        if (updated == 0) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Nie udało się zaktualizować kursu.",
                style: TextStyle(color: Colors.red),
              ),
            ),
          );
          return;
        }
        setState(() {
          _course = course;
        });
        widget.onCourseUpdate(course);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Wystąpił błąd podczas aktualizacji kursu",
              style: TextStyle(color: Colors.red),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteModule(String moduleId) async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text("Usunąć moduł?"),
            content: Text(
              "Element zostanie trwale usunięty. Tej operacji nie można cofnąć",
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  "Anuluj",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text("Usuń", style: TextStyle(color: Colors.red)),
              ),
            ],
          );
        },
      );
      if (confirmed == true) {
        await _db.deleteModule(moduleId);
        if (!mounted) return;
        await _loadModules();
      } else {
        return;
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Nie udało się usunąć modułu. Spróbuj ponownie",
            style: TextStyle(color: Colors.red),
          ),
        ),
      );
    }
  }

  Future<void> _deleteCourse() async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text("Usunąć kurs?"),
            content: Text(
              "Element zostanie trwale usunięty. Tej operacji nie można cofnąć",
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  "Anuluj",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text("Usuń", style: TextStyle(color: Colors.red)),
              ),
            ],
          );
        },
      );
      if (confirmed == true) {
        final deleted = await _db.deleteCourse(_course.id);
        if (!mounted) return;
        if (!deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Nie można usunąć kursu, ponieważ zawiera moduły.",
                style: TextStyle(color: Colors.red),
              ),
            ),
          );
        } else {
          Navigator.pop(context, true);
        }
      } else {
        return;
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Nie udało się usunąć kursu. Spróbuj ponownie",
            style: TextStyle(color: Colors.red),
          ),
        ),
      );
    }
  }

  int _calculateProgress() {
    if (_modules.isEmpty) {
      return 0;
    }
    final modules = _modules.length;
    final finishedModules = _modules.where((module) {
      return module.isCompleted == true;
    }).length;

    final progress = (finishedModules / modules) * 100;
    return progress.round();
  }

  @override
  Widget build(BuildContext context) {
    final filteredModules = _getFilteredModules();
    final progress = _calculateProgress();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _course.name,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              'Źródło: ${_course.source}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(onPressed: _editCourse, icon: Icon(Icons.edit)),
          IconButton(onPressed: _deleteCourse, icon: Icon(Icons.delete)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addModule,
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: EdgeInsets.all(5),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: "Szukaj modułu",
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(children: [Text('Postęp kursu: $progress%')]),
            ),
            LinearProgressIndicator(
              value: progress > 0 ? progress / 100 : 0,
              minHeight: 8,
              borderRadius: BorderRadius.circular(100),
              color: Colors.green,
            ),
            Expanded(
              child: Center(
                child: _isLoading
                    ? CircularProgressIndicator()
                    : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _errorMessage.toString(),
                              style: TextStyle(color: Colors.red),
                            ),
                            ElevatedButton(
                              onPressed: _loadModules,
                              child: Icon(Icons.refresh),
                            ),
                          ],
                        ),
                      )
                    : _modules.isEmpty
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.menu_book),
                          Text("Ten kurs nie ma jeszcze modułów"),
                          Text("Dodaj pierwszy moduł, aby śledzić postępy"),
                        ],
                      )
                    : filteredModules.isEmpty
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.question_mark),
                          Text("Nie znaleziono modułów"),
                        ],
                      )
                    : ListView.builder(
                        itemCount: filteredModules.length,
                        itemBuilder: (context, index) {
                          return Card(
                            child: ListTile(
                              title: Text(
                                '${filteredModules[index].order}. ${filteredModules[index].name}',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                filteredModules[index].isCompleted
                                    ? "Ukończono"
                                    : "W trakcie",
                                style: TextStyle(
                                  color: filteredModules[index].isCompleted
                                      ? Colors.green
                                      : Colors.red,
                                  fontSize: 15,
                                ),
                              ),
                              onTap: () {
                                _editModule(filteredModules[index]);
                              },
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Checkbox(
                                    value: filteredModules[index].isCompleted,
                                    onChanged: (bool? value) async {
                                      if (value == null) return;
                                      try {
                                        await _db.updateModule(
                                          filteredModules[index].id,
                                          value,
                                          filteredModules[index].name,
                                        );
                                        await _loadModules();
                                      } catch (error) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  "Nie udało się zmienić statusu modułu. Spróbuj ponownie.",
                                                ),
                                              ),
                                            );
                                      }
                                    },
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      _deleteModule(filteredModules[index].id);
                                    },
                                    icon: const Icon(Icons.delete),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
