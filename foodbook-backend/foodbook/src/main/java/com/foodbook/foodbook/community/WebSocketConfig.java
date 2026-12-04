package com.foodbook.foodbook.community;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessageDeliveryException;
import org.springframework.messaging.simp.config.ChannelRegistration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;

import java.util.Arrays;

/**
 * Live chat over STOMP on a plain WebSocket at /ws. Clients only SUBSCRIBE (to /topic/questions or
 * /topic/questions/{id}); they send messages through the REST API, which checks the login and
 * broadcasts. SEND frames from clients are refused.
 */
@Configuration
@EnableWebSocketMessageBroker
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {

	private final String[] allowedOrigins;

	public WebSocketConfig(@Value("${app.cors.allowed-origins}") String origins) {
		this.allowedOrigins = Arrays.stream(origins.split(",")).map(String::trim).toArray(String[]::new);
	}

	@Override
	public void registerStompEndpoints(StompEndpointRegistry registry) {
		registry.addEndpoint("/ws").setAllowedOriginPatterns(allowedOrigins);
	}

	@Override
	public void configureMessageBroker(MessageBrokerRegistry registry) {
		registry.enableSimpleBroker("/topic");
	}

	@Override
	public void configureClientInboundChannel(ChannelRegistration registration) {
		registration.interceptors(new ChannelInterceptor() {
			@Override
			public Message<?> preSend(Message<?> message, MessageChannel channel) {
				StompHeaderAccessor accessor = MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);
				if (accessor == null) {
					return message;
				}
				if (StompCommand.SEND.equals(accessor.getCommand())) {
					throw new MessageDeliveryException("Post messages with POST /api/questions/{id}/messages");
				}
				if (StompCommand.SUBSCRIBE.equals(accessor.getCommand())) {
					String dest = accessor.getDestination();
					if (dest == null || !dest.matches("^/topic/questions(/\\d+)?$")) {
						throw new MessageDeliveryException("Unknown topic");
					}
				}
				return message;
			}
		});
	}
}
