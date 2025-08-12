package com.enterprise.diagramtest.service;

import com.enterprise.diagramtest.model.User;
import com.enterprise.diagramtest.repository.UserRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Service layer for User operations
 * Demonstrates service layer patterns and dependency injection
 */
@Service
@Transactional
public class UserService {

    private final UserRepository userRepository;
    private final EmailService emailService;
    private final AuditService auditService;

    @Autowired
    public UserService(UserRepository userRepository, EmailService emailService, AuditService auditService) {
        this.userRepository = userRepository;
        this.emailService = emailService;
        this.auditService = auditService;
    }

    @Transactional(readOnly = true)
    public List<User> findAllUsers() {
        auditService.logAccess("USER_LIST_ACCESS");
        return userRepository.findAll();
    }

    @Transactional(readOnly = true)
    public User findUserById(Long id) {
        auditService.logAccess("USER_VIEW", id);
        return userRepository.findById(id)
            .orElseThrow(() -> new UserNotFoundException("User not found with id: " + id));
    }

    public User createUser(User user) {
        validateUserData(user);
        User savedUser = userRepository.save(user);
        emailService.sendWelcomeEmail(savedUser);
        auditService.logAction("USER_CREATED", savedUser.getId());
        return savedUser;
    }

    public User updateUser(Long id, User userDetails) {
        User existingUser = findUserById(id);
        updateUserFields(existingUser, userDetails);
        User updatedUser = userRepository.save(existingUser);
        auditService.logAction("USER_UPDATED", updatedUser.getId());
        return updatedUser;
    }

    public void deleteUser(Long id) {
        User user = findUserById(id);
        user.setActive(false);
        userRepository.save(user);
        auditService.logAction("USER_DELETED", id);
    }

    @Transactional(readOnly = true)
    public List<User> searchUsers(String query) {
        auditService.logAccess("USER_SEARCH", query);
        return userRepository.findByUsernameContainingOrEmailContaining(query, query);
    }

    @Transactional(readOnly = true)
    public List<User> findActiveUsers() {
        return userRepository.findByActiveTrue();
    }

    private void validateUserData(User user) {
        if (userRepository.existsByUsername(user.getUsername())) {
            throw new UserValidationException("Username already exists");
        }
        if (userRepository.existsByEmail(user.getEmail())) {
            throw new UserValidationException("Email already exists");
        }
    }

    private void updateUserFields(User existingUser, User userDetails) {
        existingUser.setFirstName(userDetails.getFirstName());
        existingUser.setLastName(userDetails.getLastName());
        existingUser.setEmail(userDetails.getEmail());
        // Note: Username is immutable after creation
    }

    // Custom exceptions for demonstration
    public static class UserNotFoundException extends RuntimeException {
        public UserNotFoundException(String message) {
            super(message);
        }
    }

    public static class UserValidationException extends RuntimeException {
        public UserValidationException(String message) {
            super(message);
        }
    }
}
