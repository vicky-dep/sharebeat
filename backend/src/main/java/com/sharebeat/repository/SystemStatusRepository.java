package com.sharebeat.repository;

import com.sharebeat.entity.SystemStatus;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SystemStatusRepository extends JpaRepository<SystemStatus, Long> {
}