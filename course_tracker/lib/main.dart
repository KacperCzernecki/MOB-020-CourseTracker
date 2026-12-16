import 'package:flutter/material.dart';

import 'screens/add_course_screen.dart';
import 'screens/course_details_screen.dart';
import 'models/course.dart';
import 'widgets/course_list.dart';
import 'services/database_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CourseTracker MOB-020',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final courses = <Course>[];
  final db = DatabaseService();
  final _searchController = TextEditingController();
  String? _source = null;
  bool _sortAscending = true;
  bool _isLoading = true;
  String? _errorMessage;

  Future<void> _loadCourses() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await db.getCourses();
      if (!mounted) return;
      setState(() {
        courses
          ..clear()
          ..addAll(data);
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

  List<Course> _getFilteredCourses() {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = courses.where(
      (course) =>
          (_source == null || course.source == _source) &&
          (course.name.toLowerCase().contains(query) ||
              course.source.toLowerCase().contains(query)),
    );
    final result = filtered.toList();
    result.sort(
      (a, b) => _sortAscending == true
          ? a.name.compareTo(b.name)
          : b.name.compareTo(a.name),
    );
    return result;
  }

  List<String> _getCourseSources() {
    final sources = courses.map((course) => course.source).toSet().toList();
    sources.sort();
    return sources;
  }

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredCourses = _getFilteredCourses();
    final sources = _getCourseSources();
    return Scaffold(
      appBar: AppBar(title: const Text("CourseTracker")),
      body: _isLoading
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
                    onPressed: _loadCourses,
                    child: Icon(Icons.refresh),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    labelText: "Szukaj kursu",
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    setState(() {});
                  },
                ),
                DropdownButtonFormField<String?>(
                  items: [
                    DropdownMenuItem(
                      child: Text("Wszystkie źródła"),
                      value: null,
                    ),
                    ...sources
                        .map(
                          (source) => DropdownMenuItem(
                            value: source,
                            child: Text(source),
                          ),
                        )
                        .toList(),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _source = value;
                    });
                  },
                  isDense: true,
                ),
                TextButton.icon(
                  label: _sortAscending
                      ? Text("Teraz sortujesz: A-Z")
                      : Text("Teraz sortujesz: Z-A"),
                  icon: _sortAscending
                      ? Icon(Icons.arrow_upward)
                      : Icon(Icons.arrow_downward),
                  onPressed: () {
                    setState(() {
                      _sortAscending = !_sortAscending;
                    });
                  },
                ),
                Expanded(
                  child: filteredCourses.isEmpty && courses.isNotEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.question_mark),
                            Text("Nie znaleziono kursów"),
                          ],
                        )
                      : CourseList(
                          courses: filteredCourses,
                          onCourseTap: (course) async {
                            final deleted = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CourseDetailsScreen(
                                  course: course,
                                  onCourseUpdate: (updatedCourse) {
                                    final index = courses.indexWhere(
                                      (item) => item.id == updatedCourse.id,
                                    );
                                    if (index != -1) {
                                      setState(() {
                                        courses[index] = updatedCourse;
                                      });
                                    }
                                  },
                                ),
                              ),
                            );
                            if (deleted == true) {
                              setState(() {
                                courses.removeWhere(
                                  (item) => item.id == course.id,
                                );
                              });
                            }
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final newCourse = await Navigator.push<Course>(
            context,
            MaterialPageRoute(builder: (context) => const AddCourseScreen()),
          );

          if (newCourse != null) {
            try {
              await db.insertCourse(newCourse);
              if (!mounted) return;
              setState(() {
                courses.add(newCourse);
              });
            } catch (error) {
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    "Nie udało się zapisać kursu. Spróbuj ponownie",
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              );
            }
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
