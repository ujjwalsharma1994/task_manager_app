import 'package:flutter/material.dart';
import 'package:task_manager_app/dialogs/dialog.dart';
import 'package:task_manager_app/screens/task_form_screen.dart';
import 'package:task_manager_app/services/api_service.dart';
import 'package:task_manager_app/widgets/premium_picker.dart';
import 'package:intl/intl.dart';
import 'dart:async';

void main() {
  runApp(const TaskApp());
}

class TaskApp extends StatelessWidget {
  const TaskApp({super.key});
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Task Manager',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        colorScheme: ColorScheme.light(
          primary: Colors.black,
          secondary: Colors.grey[800]!,
          surface: Colors.white,
          background: const Color(0xFFF8F9FA),
        ),
      ),
      home: const TaskListScreen(),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});
  
  @override
  TaskListScreenState createState() => TaskListScreenState();
}

class TaskListScreenState extends State<TaskListScreen> {
  List<Map<String, dynamic>> tasks = [];
  String sortBy = "createdDate";
  String searchQuery = "";
  Timer? _debounce;
  final TextEditingController searchController = TextEditingController();
  int currentPage = 0;
  bool hasMore = true;
  bool isFetchingMore = false;
  bool isLoading = true;
  String selectedFilter = "All";
  int _requestId = 0;
  String _lastSearchedQuery = "";
  late VoidCallback _scrollListener;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    fetchTasks();
    _scrollListener = () {
    if (_scrollController.position.extentAfter < 300 &&
        !isFetchingMore &&
        hasMore &&
        !isLoading) {
      loadMore();
    }
  };
    _scrollController.addListener(_scrollListener);
  }

  void showFilterPicker() {
    showPremiumPicker(
      context: context,
      title: "Filter",
      selectedValue: selectedFilter,
      onSelect: (val) {
        setState(() => selectedFilter = val ?? "All");
      },
      options: const [
        {"label": "All", "value": "All"},
        {"label": "To-Do", "value": "To-Do"},
        {"label": "In Progress", "value": "In Progress"},
        {"label": "Done", "value": "Done"},
      ],
    );
  }

  void resetAndFetch({bool clearList = true}) {
    setState(() {
      currentPage = 0;
      hasMore = true;
      isLoading = true;

      if (clearList) {
        tasks.clear();
      }
    });
    fetchTasks();
  }

  void fetchTasks() async {
    final currentRequest = ++_requestId;

    if (!mounted) return;
    setState(() => isLoading = true);

    try {
      final data = await ApiService.getTasks(
        page: 0,
        sortBy: sortBy,
        search: searchQuery,
        status: selectedFilter == "All" ? null : selectedFilter,
      );

      if (!mounted || currentRequest != _requestId) return;

      setState(() {
        tasks = List<Map<String, dynamic>>.from(data["content"] ?? []);
        currentPage = 0;
        hasMore = !(data["last"] ?? true);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed to load tasks"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted && currentRequest == _requestId) {
        setState(() => isLoading = false);
      }
    }
  }

  void loadMore() async {
    if (!hasMore || isFetchingMore || isLoading) return;

    final currentRequest = _requestId;

    setState(() => isFetchingMore = true);

    try {
      final nextPage = currentPage + 1;

      final data = await ApiService.getTasks(
        page: nextPage,
        sortBy: sortBy,
        search: searchQuery,
        status: selectedFilter == "All" ? null : selectedFilter,
      );

      if (!mounted || currentRequest != _requestId) return;

      setState(() {
        tasks.addAll(List<Map<String, dynamic>>.from(data["content"] ?? []));
        currentPage = nextPage;
        hasMore = !(data["last"] ?? true);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed to load more tasks"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted && currentRequest == _requestId) {
        setState(() => isFetchingMore = false);
      }
    }
  }

  Color getStatusColor(String? status) {
    switch (status) {
      case "Done":
        return Colors.green;
      case "In Progress":
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  bool isTaskBlocked(Map<String, dynamic> task, Map<String, Map<String, dynamic>> taskMap) {
    final blockedById = task["blockedBy"]?.toString();
    if (blockedById == null || blockedById.isEmpty) return false;
    final blockingTask = taskMap[blockedById];
    return blockingTask != null && (blockingTask["status"] ?? "") != "Done";
  }

  void showSortPicker() {
    showPremiumPicker(
      context: context,
      title: "Sort",
      selectedValue: sortBy,
      onSelect: (val) {
        setState(() => sortBy = val ?? "createdDate");
        resetAndFetch();
      },
      options: const [
        {"label": "Newest First", "value": "createdDate"},
        {"label": "Status", "value": "status"},
      ],
    );
  }

  String getDaysLeft(dynamic dateValue) {
    if (dateValue == null) return "No due date";
    DateTime taskDate;
    if (dateValue is String) {
      taskDate = DateTime.tryParse(dateValue) ?? DateTime.now();
    } else if (dateValue is DateTime) {
      taskDate = dateValue;
    } else {
      return "Invalid date";
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDate = DateTime(taskDate.year, taskDate.month, taskDate.day);
    final difference = dueDate.difference(today).inDays;
    if (difference < 0) {
      final formatter = DateFormat('MMM d, yyyy');
      return "Overdue • Due ${formatter.format(taskDate)}";
    } else if (difference == 0) {
      return "Due today";
    } else if (difference == 1) {
      return "Due tomorrow";
    } else {
      return "$difference days left";
    }
  }

  Future<bool?> confirmDelete(BuildContext context, String title) {
    return showDeleteDialog(context, title);
  }

  Widget _highlightText(String text, String query) {
  if (query.isEmpty) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  final lowerText = text.toLowerCase();
  final lowerQuery = query.toLowerCase();

  final spans = <TextSpan>[];
  int start = 0;

  while (true) {
    final index = lowerText.indexOf(lowerQuery, start);

    if (index < 0) {
      spans.add(TextSpan(text: text.substring(start)));
      break;
    }

    if (index > start) {
      spans.add(TextSpan(text: text.substring(start, index)));
    }

    spans.add(TextSpan(
      text: text.substring(index, index + query.length),
      style: const TextStyle(
        backgroundColor: Colors.yellow,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
    ));

    start = index + query.length;
  }

  return RichText(
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    text: TextSpan(
      style: const TextStyle(
        color: Colors.black,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      children: spans,
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final displayTasks = tasks;
    final Map<String, Map<String, dynamic>> taskMap = {
      for (var t in tasks)
        if (t["id"] != null) t["id"].toString(): t,
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          "My Tasks",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterChips(),
          if (displayTasks.isNotEmpty) _buildTaskCount(displayTasks.length),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayTasks.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: displayTasks.length + (isFetchingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= displayTasks.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          return _buildTaskItem(displayTasks[index], taskMap);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.black,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TaskFormScreen(tasks: tasks),
            ),
          );
          if (result == true) {
            resetAndFetch();
            if (_scrollController.hasClients) {
               _scrollController.jumpTo(0);
            } 
          }
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() => searchQuery = value.toLowerCase());

          if (_debounce?.isActive ?? false) _debounce!.cancel();

          _debounce = Timer(const Duration(milliseconds: 300), () {
            if (searchQuery == _lastSearchedQuery) return;

            _lastSearchedQuery = searchQuery;
            resetAndFetch(clearList: false);
          });
        },
        decoration: InputDecoration(
          hintText: "Search tasks by title or description...",
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: (isLoading && searchQuery.isNotEmpty)
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () {
                        searchController.clear();
                        setState(() => searchQuery = "");
                        resetAndFetch(); // important for API search
                      },
                    )
                  : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.black),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildFilterChip("All", selectedFilter == "All"),
          const SizedBox(width: 12),
          _buildFilterChip("To-Do", selectedFilter == "To-Do"),
          const SizedBox(width: 12),
          _buildFilterChip("In Progress", selectedFilter == "In Progress"),
          const SizedBox(width: 12),
          _buildFilterChip("Done", selectedFilter == "Done"),
          const SizedBox(width: 12),
          Container(
            width: 1,
            height: 32,
            color: Colors.grey.shade300,
          ),
          const SizedBox(width: 12),
          _buildSortChip(),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        if (_debounce?.isActive ?? false) _debounce!.cancel();

        setState(() => selectedFilter = label);
        resetAndFetch();
      },
      backgroundColor: Colors.white,
      selectedColor: Colors.black.withOpacity(0.05),
      checkmarkColor: Colors.black,
      labelStyle: TextStyle(
        color: isSelected ? Colors.black : Colors.grey[700],
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 13,
      ),
      side: BorderSide(
        color: isSelected ? Colors.black : Colors.grey.shade300,
        width: 1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: const StadiumBorder(),
    );
  }

  Widget _buildSortChip() {
    return ActionChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sort, size: 18, color: Colors.grey[700]),
          const SizedBox(width: 6),
          Text(
            sortBy == "createdDate" ? "Newest First" : "Sort by Status",
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey[600]),
        ],
      ),
      onPressed: showSortPicker,
      backgroundColor: Colors.white,
      side: BorderSide(color: Colors.grey.shade300),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    );
  }

  Widget _buildTaskCount(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        "$count ${count == 1 ? 'task' : 'tasks'}",
        style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildTaskItem(Map<String, dynamic> task, Map<String, Map<String, dynamic>> taskMap) {
    final title = (task["title"] ?? "").toString();
    final description = (task["description"] ?? "").toString();
    final status = (task["status"] ?? "To-Do").toString();
    final statusColor = getStatusColor(status);
    final statusBgColor = statusColor.withOpacity(0.1);
    final isBlocked = isTaskBlocked(task, taskMap);
    final dueDateText = getDaysLeft(task["date"]);
    final isOverdue = dueDateText.contains("Overdue");

    return Dismissible(
      key: Key(task["id"].toString()),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        // Show confirmation dialog BEFORE dismissing
        final confirm = await confirmDelete(context, title);
        if (!mounted) return false;
        
        if (confirm == true) {
          try {
            // Delete the task
            await ApiService.deleteTask(
              (task["id"] ?? "").toString(),
            );
            if (!mounted) return false;
            
            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Task deleted successfully"),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
            return true; // Allow dismissal
          } catch (e) {
            if (!mounted) return false;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Failed to delete task"),
                backgroundColor: Colors.red,
              ),
            );
            return false; // Prevent dismissal
          }
        }
        return false; // Cancel dismissal
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.delete,
          color: Colors.white,
          size: 30,
        ),
      ),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TaskFormScreen(
                  tasks: tasks,
                  existingTask: task,
                ),
              ),
            );
            if (result == true) {
              resetAndFetch();
              if (_scrollController.hasClients) {
                _scrollController.jumpTo(0);
              }
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border(
                left: BorderSide(
                  color: statusColor,
                  width: 6,
                ),
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title Row with Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _highlightText(title, searchQuery),
                    ),
                    const SizedBox(width: 8),
                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Description
                if (description.isNotEmpty)
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                
                if (description.isNotEmpty) const SizedBox(height: 12),
                
                // Due Date and Blocked Status
                Row(
                  children: [
                    Icon(
                      isOverdue ? Icons.warning_amber_rounded : Icons.calendar_today,
                      size: 14,
                      color: isOverdue ? Colors.red : Colors.grey[500],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dueDateText,
                      style: TextStyle(
                        fontSize: 12,
                        color: isOverdue ? Colors.red : Colors.grey[600],
                        fontWeight: isOverdue ? FontWeight.w500 : FontWeight.normal,
                      ),
                    ),
                    if (isBlocked) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.block,
                              size: 12,
                              color: Colors.red,
                            ),
                            SizedBox(width: 4),
                            Text(
                              "Blocked",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.red,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle),
            child: Icon(Icons.task_alt, size: 60, color: Colors.grey[400]),
          ),
          const SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty ? "No matching tasks" : "No tasks yet",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[700]),
          ),
          const SizedBox(height: 8),
          Text(
            searchQuery.isNotEmpty ? "Try adjusting your search" : "Tap the + button to create your first task",
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }
}