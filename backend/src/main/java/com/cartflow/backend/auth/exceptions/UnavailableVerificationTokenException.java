package com.cartflow.backend.auth.exceptions;

import com.cartflow.backend.common.exceptions.CartflowException;
import org.springframework.http.HttpStatus;

public class UnavailableVerificationTokenException extends CartflowException {
    public UnavailableVerificationTokenException(String message) {
        super(message, HttpStatus.BAD_REQUEST);
    }
}
