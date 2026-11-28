package com.sharebeat.service;

import com.sharebeat.dto.SystemStatusResponse;
import com.sharebeat.repository.SystemStatusRepository;
import org.springframework.stereotype.Service;

import java.util.Optional;

@Service
public class SystemStatusService {

    private static final long STATUS_ID = 1L;

    private final SystemStatusRepository repository;

    public SystemStatusService(SystemStatusRepository repository) {
        this.repository = repository;
    }

    public Optional<SystemStatusResponse> getStatus() {
        return repository.findById(STATUS_ID)
                .map(status -> new SystemStatusResponse(status.getId(), status.getMessage()));
    }
}