package com.java.app.taskManager.repository;

import com.java.app.taskManager.entity.Task;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TaskRepository extends JpaRepository<Task, String> {

    Page<Task> findByStatus(String status, Pageable pageable);

    @Query("""
        SELECT t FROM Task t
        WHERE (
            LOWER(t.title) LIKE CONCAT('%', :search, '%')
            OR t.description LIKE CONCAT('%', :search, '%')
        )
    """)
    Page<Task> searchTasks(
            @Param("search") String search,
            Pageable pageable
    );

    @Query("""
        SELECT t FROM Task t
        WHERE (
            LOWER(t.title) LIKE CONCAT('%', :search, '%')
            OR t.description LIKE CONCAT('%', :search, '%')
        )
        AND t.status = :status
    """)
    Page<Task> searchByStatus(
            @Param("search") String search,
            @Param("status") String status,
            Pageable pageable
    );
}