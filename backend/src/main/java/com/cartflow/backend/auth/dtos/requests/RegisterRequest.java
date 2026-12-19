package com.cartflow.backend.auth.dtos.requests;

import com.cartflow.backend.common.validation.BcryptPasswordLength;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import org.hibernate.validator.constraints.CodePointLength;

public record RegisterRequest(
        @NotBlank(message = "El email es obligatorio")
        @Email(message = "El email debe ser válido")
        @Size(max = 100, message = "El email no puede tener más de 100 caracteres")
        String email,
        @NotNull(message = "La contraseña es obligatoria")
        @CodePointLength(min = 8, message = "La contraseña debe tener al menos 8 caracteres")
        @BcryptPasswordLength
        String password,
        @NotBlank(message = "El nombre es obligatorio")
        @Size(max = 100, message = "El nombre no puede tener más de 100 caracteres")
        String name,
        @Pattern(regexp = "^\\+[1-9][0-9]{1,14}$", message = "El número telefónico debe tener un formato internacional válido")
        String phoneNumber
) {}
