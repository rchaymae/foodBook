package com.foodbook.foodbook.security;

import com.foodbook.foodbook.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.temporal.ChronoUnit;

@Service
@RequiredArgsConstructor
public class TokenService {

	private final JwtEncoder encoder;
	private final JwtProperties props;

	/** The token subject is the user id, so renaming a user never invalidates their token. */
	public String createToken(User user) {
		Instant now = Instant.now();
		JwtClaimsSet claims = JwtClaimsSet.builder()
				.issuer(props.issuer())
				.issuedAt(now)
				.expiresAt(now.plus(props.expirationMinutes(), ChronoUnit.MINUTES))
				.subject(String.valueOf(user.getId()))
				.claim("username", user.getUsername())
				.build();
		JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
		return encoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
	}
}
