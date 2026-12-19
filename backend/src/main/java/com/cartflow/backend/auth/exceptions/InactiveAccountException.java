package com.cartflow.backend.auth.exceptions;

import com.cartflow.backend.common.exceptions.CartflowException;
import org.springframework.http.HttpStatus;

public class InactiveAccountException extends CartflowException {
    public InactiveAccountException() {
        super("La cuenta está desactivada.", HttpStatus.FORBIDDEN);
    }
}
