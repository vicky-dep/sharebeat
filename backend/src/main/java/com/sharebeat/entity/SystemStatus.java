package com.sharebeat.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "system_status")
public class SystemStatus {

    @Id
    private Long id;

    @Column(name = "message", nullable = false, length = 255)
    private String message;

    protected SystemStatus() {
    }

    public Long getId() {
        return id;
    }

    public String getMessage() {
        return message;
    }
}