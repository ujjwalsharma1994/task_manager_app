package com.java.app.taskManager.dto;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDate;

@Data
@AllArgsConstructor
public class TaskResponse {
    private String id;
    private String title;
    private String description;
    private LocalDate date;
    private String status;
    private String blockedBy;
}