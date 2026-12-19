package com.cartflow.backend.user.entity;

import com.cartflow.backend.user.enums.VerificationTokenPurpose;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.Generated;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;
import org.hibernate.generator.EventType;

import java.time.Instant;

@Entity
@Table(name = "email_verification_token", uniqueConstraints = {
        @UniqueConstraint(name = "verification_token_hash_unique", columnNames = "token_hash"),
        @UniqueConstraint(name = "verification_token_current_user_unique", columnNames = "current_user_id")
}, indexes = @Index(name = "verification_token_user_purpose_created_idx", columnList = "user_id, purpose, created_at"))
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class EmailVerificationToken {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false, foreignKey = @ForeignKey(name = "verification_token_user_FK"))
    private User user;

    @Column(name = "token_hash", nullable = false, length = 64, columnDefinition = "char(64)")
    private String tokenHash;

    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.VARCHAR)
    @Column(nullable = false, length = 10)
    private VerificationTokenPurpose purpose;

    @Column(name = "created_at", nullable = false, updatable = false, columnDefinition = "timestamp(3)")
    private Instant createdAt;

    @Column(name = "expires_at", nullable = false, columnDefinition = "timestamp(3)")
    private Instant expiresAt;

    @Column(name = "used_at", columnDefinition = "timestamp(3)")
    private Instant usedAt;

    @Column(name = "invalidated_at", columnDefinition = "timestamp(3)")
    private Instant invalidatedAt;

    @Generated(event = {EventType.INSERT, EventType.UPDATE})
    @Column(name = "current_user_id", insertable = false, updatable = false)
    private Long currentUserId;
}
