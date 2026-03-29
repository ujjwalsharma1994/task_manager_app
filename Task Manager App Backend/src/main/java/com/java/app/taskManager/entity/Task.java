package com.java.app.taskManager.entity;

import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.persistence.*;
import jakarta.validation.constraints.FutureOrPresent;
import jakarta.validation.constraints.Size;
import lombok.Data;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Data
@Table(indexes = {
                @Index(name = "idx_created_date", columnList = "createdDate"),
                @Index(name = "idx_status_created", columnList = "status, createdDate")
        }
)
public class Task {

    @Id
    @GeneratedValue(generator = "uuid")
    @Column(unique = true, nullable = false, length = 36)
    private String id;
    @Size(max = 200, message = "Title must be less than 200 characters")
    private String title;
    @Lob
    private String description;
    private String status;
    @FutureOrPresent(message = "Due date cannot be in the past")
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate date;
    @CreationTimestamp
    private LocalDateTime createdDate;
    private String blockedBy;
}