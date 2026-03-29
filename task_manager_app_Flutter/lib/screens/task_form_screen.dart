import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:task_manager_app/services/api_service.dart';
import 'package:task_manager_app/widgets/premium_picker.dart';
import 'package:intl/intl.dart';

class TaskFormScreen extends StatefulWidget {
  final List<Map<String, dynamic>> tasks;
  final Map<String, dynamic>? existingTask;

  const TaskFormScreen({
    super.key,
    required this.tasks,
    this.existingTask,
  });

  @override
  TaskFormScreenState createState() => TaskFormScreenState();
}

class TaskFormScreenState extends State<TaskFormScreen> {
  final titleController = TextEditingController();
  final descController = TextEditingController();

  String selectedStatus = "To-Do";
  DateTime? selectedDate;
  String? selectedBlockedTaskId;

  bool isSaving = false;
  String? titleError;

  @override
  void initState() {
    super.initState();

    final task = widget.existingTask;
    if (task != null) {
      titleController.text = task["title"]?.toString() ?? "";
      descController.text = task["description"]?.toString() ?? "";
      selectedStatus = task["status"]?.toString() ?? "To-Do";
      selectedBlockedTaskId = task["blockedBy"]?.toString();

      final dateStr = task["date"];
      if (dateStr != null && dateStr.toString().isNotEmpty) {
        selectedDate = DateTime.tryParse(dateStr.toString());
      }
    }
  }

  void showStatusPicker() {
    showPremiumPicker(
      context: context,
      title: "Status",
      selectedValue: selectedStatus,
      onSelect: (val) {
        if (val != null) {
          setState(() => selectedStatus = val);
        }
      },
      options: const [
        {"label": "To-Do", "value": "To-Do"},
        {"label": "In Progress", "value": "In Progress"},
        {"label": "Done", "value": "Done"},
      ],
    );
  }

  void showBlockedPicker() {
    final options = [
      const {"label": "None", "value": null},
      ...widget.tasks
          .where((t) => t["id"] != widget.existingTask?["id"])
          .map((t) => {
                "label": t["title"]?.toString() ?? "Untitled",
                "value": t["id"]?.toString()
              })
    ];

    showPremiumPicker(
      context: context,
      title: "Blocked By",
      selectedValue: selectedBlockedTaskId,
      onSelect: (val) {
        setState(() => selectedBlockedTaskId = val);
      },
      options: options,
    );
  }

  Future<void> pickDate() async {
    DateTime tempDate = selectedDate ?? DateTime.now();
    final today = DateTime.now();

    final minDate = widget.existingTask == null
        ? DateTime(today.year, today.month, today.day)
        : DateTime(2020);

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: 400,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Select Due Date",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: CalendarDatePicker(
                      initialDate: tempDate.isBefore(minDate) ? minDate : tempDate,
                      firstDate: minDate,
                      lastDate: DateTime(2100),
                      onDateChanged: (date) {
                        setModalState(() => tempDate = date);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => selectedDate = tempDate);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Confirm Date",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  void saveTask() async {
    final title = titleController.text.trim();

    if (title.isEmpty) {
      setState(() => titleError = "Title is required");
      return;
    }

    if (title.length > 200) {
      setState(() => titleError = "Max 200 characters allowed");
      return;
    }

    setState(() {
      isSaving = true;
      titleError = null;
    });

    try {
      final payload = {
        "id": widget.existingTask?["id"],
        "title": title,
        "description": descController.text,
        "status": selectedStatus,
        "date": formattedDate(),
        "blockedBy": selectedBlockedTaskId,
      };

      final cleanPayload = Map<String, dynamic>.from(payload)
        ..removeWhere((key, value) => value == null);

      if (cleanPayload.containsKey("id") && cleanPayload["id"] != null) {
        await ApiService.updateTask(cleanPayload["id"].toString(), cleanPayload);
      } else {
        await ApiService.createTask(cleanPayload);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      try {
        final errorStr = e.toString().replaceFirst("Exception: ", "");
        final decoded = jsonDecode(errorStr);

        if (decoded is Map && decoded.containsKey("title")) {
          setState(() {
            titleError = decoded["title"]?.toString();
          });
          return;
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Failed to save task${e.toString().isNotEmpty ? ": ${e.toString()}" : ""}",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  String? formattedDate() {
    return selectedDate?.toIso8601String().split('T').first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.existingTask == null ? "Create New Task" : "Edit Task",
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title field
            _buildFormField(
              label: "Task Title",
              icon: Icons.title,
              required: true,
              child: TextField(
                controller: titleController,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: "Enter a descriptive title",
                  errorText: titleError,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black),
                  ),
                  counterText: "",
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Description field
            _buildFormField(
              label: "Description",
              icon: Icons.description,
              child: TextField(
                controller: descController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: "Add more details (optional)",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  alignLabelWithHint: true,
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Status and Date row
            Row(
              children: [
                Expanded(
                  child: _buildFormField(
                    label: "Status",
                    icon: Icons.flag,
                    child: _buildStatusSelector(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildFormField(
                    label: "Due Date",
                    icon: Icons.calendar_today,
                    child: _buildDateSelector(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Blocked by
            _buildFormField(
              label: "Blocked By",
              icon: Icons.block,
              child: _buildBlockedBySelector(),
            ),
            
            const SizedBox(height: 32),
            
            // Save button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isSaving ? null : saveTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        "Save Task",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required IconData icon,
    required Widget child,
    bool required = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
            if (required)
              Text(
                " *",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.red[400],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildStatusSelector() {
    Color getStatusColor() {
      switch (selectedStatus) {
        case "Done":
          return Colors.green;
        case "In Progress":
          return Colors.orange;
        default:
          return Colors.blue;
      }
    }

    return GestureDetector(
      onTap: showStatusPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: getStatusColor(),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                selectedStatus,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: Colors.grey[600], size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return GestureDetector(
      onTap: pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 16,
              color: Colors.grey[600],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                selectedDate == null
                    ? "Select date"
                    : DateFormat('MMM dd, yyyy').format(selectedDate!),
                style: TextStyle(
                  fontSize: 14,
                  color: selectedDate == null ? Colors.grey[400] : Colors.black,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: Colors.grey[600], size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedBySelector() {
    String blockedText = "None";

    if (selectedBlockedTaskId != null && selectedBlockedTaskId!.isNotEmpty) {
      final found = widget.tasks.firstWhere(
        (t) => t["id"]?.toString() == selectedBlockedTaskId,
        orElse: () => {},
      );
      blockedText = found["title"]?.toString() ?? "None";
    }

    return GestureDetector(
      onTap: showBlockedPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.block,
              size: 16,
              color: selectedBlockedTaskId != null ? Colors.red : Colors.grey[600],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                blockedText,
                style: TextStyle(
                  fontSize: 14,
                  color: selectedBlockedTaskId != null ? Colors.black : Colors.grey[600],
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: Colors.grey[600], size: 20),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    descController.dispose();
    super.dispose();
  }
}