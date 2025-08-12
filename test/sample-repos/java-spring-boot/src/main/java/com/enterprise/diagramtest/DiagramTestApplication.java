package com.enterprise.diagramtest;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.cloud.openfeign.EnableFeignClients;

/**
 * Main application class for the Diagram Test Service
 * Demonstrates Spring Boot application structure for diagram generation testing
 */
@SpringBootApplication
@EnableFeignClients
public class DiagramTestApplication {

    public static void main(String[] args) {
        SpringApplication.run(DiagramTestApplication.class, args);
    }
}
