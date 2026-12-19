package com.cartflow.backend.auth.dtos.requests;

import com.cartflow.backend.common.validation.BcryptPasswordLength;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record LoginRequest(
        @NotBlank(message = "El email es obligatorio")
        @Email(message = "El email debe ser válido")
        @Size(max = 100, message = "El email no puede tener más de 100 caracteres")
        String email,
        @NotNull(message = "La contraseña es obligatoria")
        @Size(min = 1, message = "La contraseña es obligatoria")
        @BcryptPasswordLength
        String password
) {}
