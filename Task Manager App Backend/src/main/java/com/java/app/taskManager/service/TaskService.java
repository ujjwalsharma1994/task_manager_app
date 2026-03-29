package com.java.app.taskManager.service;

import com.java.app.taskManager.dto.*;
import com.java.app.taskManager.entity.Task;
import com.java.app.taskManager.exception.ResourceNotFoundException;
import com.java.app.taskManager.repository.TaskRepository;

import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.*;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Service
@RequiredArgsConstructor
public class TaskService {

    private final TaskRepository repo;

    public PageResponse<TaskResponse> getTasks(int page, int size, String sortBy, String search, String status) {

        Pageable pageable = PageRequest.of(page, size, Sort.by(sortBy).descending());

        String normalizedSearch = (search == null) ? "" : search.trim().toLowerCase();

        Page<Task> result;

        if (!normalizedSearch.isEmpty() && status != null && !status.equals("All")) {
            result = repo.searchByStatus(normalizedSearch, status, pageable);
        } else if (!normalizedSearch.isEmpty()) {
            result = repo.searchTasks(normalizedSearch, pageable);
        } else if (status != null && !status.equals("All")) {
            result = repo.findByStatus(status, pageable);
        } else {
            result = repo.findAll(pageable);
        }

        return new PageResponse<>(
                result.map(this::toResponse).getContent(),
                result.getNumber(),
                result.getSize(),
                result.isLast()
        );
    }

    public TaskResponse create(TaskRequest request) {
        Task task = toEntity(request);
        return toResponse(repo.save(task));
    }

    public TaskResponse update(String id, TaskRequest request) {
        Task existing = repo.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));

        existing.setTitle(request.getTitle());
        existing.setDescription(request.getDescription());
        existing.setDate(request.getDate() != null ? LocalDate.parse(request.getDate()) : null);
        existing.setStatus(request.getStatus());
        existing.setBlockedBy(request.getBlockedBy());

        return toResponse(repo.save(existing));
    }

    public void delete(String id) {
        if (!repo.existsById(id)) {
            throw new ResourceNotFoundException("Task not found");
        }
        repo.deleteById(id);
    }

    private TaskResponse toResponse(Task task) {
        return new TaskResponse(task.getId(), task.getTitle(), task.getDescription(), task.getDate() != null ? task.getDate() : null, task.getStatus(), task.getBlockedBy());
    }

    private Task toEntity(TaskRequest request) {
        Task task = new Task();
        task.setTitle(request.getTitle());
        task.setDescription(request.getDescription());
        if (request.getDate() != null) {
            task.setDate(LocalDate.parse(request.getDate()));
        }
        task.setCreatedDate(LocalDateTime.now());
        task.setStatus(request.getStatus());
        task.setBlockedBy(request.getBlockedBy());
        return task;
    }
}