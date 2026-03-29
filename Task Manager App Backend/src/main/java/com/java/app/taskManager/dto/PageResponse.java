package com.java.app.taskManager.dto;

import lombok.Data;

import java.util.List;

@Data
public class PageResponse<T> {

    private List<T> content;
    private int page;
    private int size;
    private boolean last;

    public PageResponse(List<T> content, int page, int size, boolean last) {
        this.content = content;
        this.page = page;
        this.size = size;
        this.last = last;
    }

}