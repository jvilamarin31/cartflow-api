package com.cartflow.backend.auth.service;

import com.cartflow.backend.auth.dtos.requests.LoginRequest;
import com.cartflow.backend.auth.dtos.requests.RegisterRequest;
import com.cartflow.backend.auth.dtos.responses.LoginResponse;
import com.cartflow.backend.auth.dtos.responses.RegisterResponse;
import com.cartflow.backend.auth.exceptions.*;
import com.cartflow.backend.common.jwt.JwtService;
import com.cartflow.backend.common.notification.EmailService;
import com.cartflow.backend.user.entity.User;
import com.cartflow.backend.user.enums.Role;
import com.cartflow.backend.user.repository.UserRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.Optional;

@Service
public class AuthService {

    @Value("${app.email.verification.expiration-hours}")
    private long expirationHours;
    private static final int TOKEN_BYTES = 32;

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final EmailService emailService;
    private final SecureRandom secureRandom = new SecureRandom();

    public AuthService(UserRepository userRepository, PasswordEncoder passwordEncoder, JwtService jwtService, EmailService emailService) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.emailService = emailService;
    }

    public RegisterResponse register(RegisterRequest request) {
        Optional<User> userByEmail = userRepository.findByEmail(request.email());
        if (userByEmail.isPresent()) {
            throw new EmailAlreadyExistsException(request.email());
        }

        String verificationToken = generateVerificationToken();
        LocalDateTime expiresAt = LocalDateTime.now().plusHours(expirationHours);

        User user = User.builder()
                .email(request.email())
                .password(passwordEncoder.encode(request.password()))
                .name(request.name())
                .role(Role.USER)
                .emailVerified(false)
                .verificationToken(verificationToken)
                .verificationTokenExpiresAt(expiresAt)
                .build();

        User savedUser = userRepository.save(user);
        emailService.sendVerificationEmail(savedUser, verificationToken);
        return new RegisterResponse(savedUser.getId(),savedUser.getEmail(),savedUser.getRole());
    }

    private String generateVerificationToken() {
        byte[] bytes = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    public void verifyEmail(String token) {
        Optional<User> userByToken = userRepository.findByVerificationToken(token);
        if (userByToken.isEmpty()) {
            throw new InvalidVerificationTokenException();
        }

        User userExist = userByToken.get();
        if (userExist.getVerificationTokenExpiresAt().isBefore(LocalDateTime.now())) {
            throw new ExpiredVerificationTokenException();
        }

        userExist.setEmailVerified(true);
        userExist.setVerificationToken(null);
        userExist.setVerificationTokenExpiresAt(null);
        userRepository.save(userExist);
    }

    public LoginResponse login(LoginRequest request) {
        Optional<User> userByEmail = userRepository.findByEmail(request.email());
        if (userByEmail.isEmpty()) {
            throw new InvalidCredentialsException();
        }

        User userExist = userByEmail.get();
        if (!passwordEncoder.matches(request.password(), userExist.getPassword())) {
            throw new InvalidCredentialsException();
        }
        if (!userExist.getEmailVerified()) {
            throw new EmailNotVerifiedException();
        }

        String token = jwtService.getToken(userExist);
        return new LoginResponse(token, userExist.getId(), userExist.getName(), userExist.getEmail(), userExist.getRole());
    }


}
