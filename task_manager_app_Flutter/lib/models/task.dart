enum TaskStatus { todo, inProgress, done }

class Task {
  String title;
  String description;
  DateTime dueDate;
  TaskStatus status;
  String? blockedByTaskId;

  Task({
    required this.title,
    required this.description,
    required this.dueDate,
    required this.status,
    this.blockedByTaskId,
  });
}