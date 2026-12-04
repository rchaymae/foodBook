package com.foodbook.foodbook;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class FoodbookApplication {

	public static void main(String[] args) {
		SpringApplication.run(FoodbookApplication.class, args);
	}

}
