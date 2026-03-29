package com.java.app.taskManager.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class TaskRequest {
    @NotBlank
    private String title;
    private String description;
    private String date;
    private String status;
    private String blockedBy;
}