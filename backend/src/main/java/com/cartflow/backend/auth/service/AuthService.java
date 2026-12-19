package com.cartflow.backend.auth.service;

import com.cartflow.backend.auth.dtos.requests.LoginRequest;
import com.cartflow.backend.auth.dtos.requests.RegisterRequest;
import com.cartflow.backend.auth.dtos.responses.LoginResponse;
import com.cartflow.backend.auth.dtos.responses.RegisterResponse;
import com.cartflow.backend.auth.exceptions.EmailAlreadyExistsException;
import com.cartflow.backend.auth.exceptions.EmailNotVerifiedException;
import com.cartflow.backend.auth.exceptions.ExpiredVerificationTokenException;
import com.cartflow.backend.auth.exceptions.InactiveAccountException;
import com.cartflow.backend.auth.exceptions.InvalidCredentialsException;
import com.cartflow.backend.auth.exceptions.InvalidVerificationTokenException;
import com.cartflow.backend.auth.exceptions.UnavailableVerificationTokenException;
import com.cartflow.backend.common.jwt.JwtService;
import com.cartflow.backend.common.notification.EmailService;
import com.cartflow.backend.user.entity.EmailVerificationToken;
import com.cartflow.backend.user.entity.User;
import com.cartflow.backend.user.enums.Role;
import com.cartflow.backend.user.enums.VerificationTokenPurpose;
import com.cartflow.backend.user.repository.EmailVerificationTokenRepository;
import com.cartflow.backend.user.repository.UserRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;

@Service
public class AuthService {

    @Value("${app.email.verification.expiration-hours}")
    private long expirationHours;
    private static final int TOKEN_BYTES = 32;

    private final UserRepository userRepository;
    private final EmailVerificationTokenRepository verificationTokenRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final EmailService emailService;
    private final TransactionTemplate transactionTemplate;
    private final SecureRandom secureRandom = new SecureRandom();

    public AuthService(UserRepository userRepository, EmailVerificationTokenRepository verificationTokenRepository,
                       PasswordEncoder passwordEncoder, JwtService jwtService, EmailService emailService,
                       PlatformTransactionManager transactionManager) {
        this.userRepository = userRepository;
        this.verificationTokenRepository = verificationTokenRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.emailService = emailService;
        this.transactionTemplate = new TransactionTemplate(transactionManager);
        this.transactionTemplate.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    public RegisterResponse register(RegisterRequest request) {
        if (userRepository.findByEmail(request.email()).isPresent()) {
            throw new EmailAlreadyExistsException(request.email());
        }

        String verificationToken = generateVerificationToken();
        User user = User.builder()
                .email(request.email())
                .password(passwordEncoder.encode(request.password()))
                .name(request.name())
                .phoneNumber(request.phoneNumber())
                .role(Role.USER)
                .active(false)
                .emailVerified(false)
                .activationBlocked(false)
                .tokenVersion(0)
                .build();

        User savedUser;
        try {
            savedUser = transactionTemplate.execute(status -> {
                User persistedUser = userRepository.save(user);
                Instant issuedAt = Instant.now().truncatedTo(ChronoUnit.MILLIS);
                EmailVerificationToken token = EmailVerificationToken.builder()
                        .user(persistedUser)
                        .tokenHash(hashVerificationToken(verificationToken))
                        .purpose(VerificationTokenPurpose.INITIAL)
                        .createdAt(issuedAt)
                        .expiresAt(issuedAt.plus(expirationHours, ChronoUnit.HOURS))
                        .build();
                verificationTokenRepository.save(token);
                return persistedUser;
            });
        } catch (DataIntegrityViolationException exception) {
            // The database also enforces email uniqueness when registrations race.
            if (userRepository.findByEmail(request.email()).isPresent()) {
                throw new EmailAlreadyExistsException(request.email());
            }
            throw exception;
        }

        emailService.sendVerificationEmail(savedUser, verificationToken);
        return RegisterResponse.from(savedUser);
    }

    private String generateVerificationToken() {
        byte[] bytes = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private String hashVerificationToken(String token) {
        try {
            byte[] hash = MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 no está disponible", exception);
        }
    }

    @Transactional
    public void verifyEmail(String token) {
        String hash = hashVerificationToken(token);
        Long userId = verificationTokenRepository.findUserIdByTokenHash(hash)
                .orElseThrow(InvalidVerificationTokenException::new);
        User user = userRepository.findByIdForUpdate(userId)
                .orElseThrow(InvalidVerificationTokenException::new);
        EmailVerificationToken verificationToken = verificationTokenRepository.findByTokenHashForUpdate(hash)
                .orElseThrow(InvalidVerificationTokenException::new);

        if (verificationToken.getUsedAt() != null) {
            throw new UnavailableVerificationTokenException("El enlace de verificación ya fue utilizado.");
        }
        if (verificationToken.getInvalidatedAt() != null) {
            throw new UnavailableVerificationTokenException("El enlace de verificación fue sustituido.");
        }
        Instant now = Instant.now().truncatedTo(ChronoUnit.MILLIS);
        if (!now.isBefore(verificationToken.getExpiresAt())) {
            throw new ExpiredVerificationTokenException();
        }

        verificationToken.setUsedAt(now);
        user.setEmailVerified(true);
        if (!user.isActivationBlocked()) {
            user.setActive(true);
        }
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
        if (!userExist.isEmailVerified()) {
            throw new EmailNotVerifiedException();
        }
        if (!userExist.isActive()) {
            throw new InactiveAccountException();
        }

        String token = jwtService.getToken(userExist);
        return new LoginResponse(token, userExist.getId(), userExist.getName(), userExist.getEmail(), userExist.getRole());
    }
}
