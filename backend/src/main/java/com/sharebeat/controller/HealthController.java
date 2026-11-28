package com.sharebeat.controller;

import com.sharebeat.dto.SystemStatusResponse;
import com.sharebeat.service.SystemStatusService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/health")
@CrossOrigin(origins = "http://localhost:4200")
public class HealthController {

    private final SystemStatusService service;

    public HealthController(SystemStatusService service) {
        this.service = service;
    }

    @GetMapping
    public ResponseEntity<SystemStatusResponse> getHealth() {
        return service.getStatus()
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }
}