package com.foodbook.foodbook.media;

import com.foodbook.foodbook.common.BadRequestException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

/**
 * Stores uploaded pictures (review photos, avatars, place photos) on disk and serves them
 * under /media/{file} (see {@link MediaWebConfig}). Swap this class for S3 to go to the cloud.
 */
@Service
public class MediaStorage {

	private static final Set<String> IMAGE_EXTENSIONS = Set.of("jpg", "jpeg", "png", "webp", "gif");

	private final Path dir;

	public MediaStorage(@Value("${app.media.dir}") String dir) {
		this.dir = Path.of(dir).toAbsolutePath().normalize();
		try {
			Files.createDirectories(this.dir);
		} catch (IOException e) {
			throw new UncheckedIOException("Cannot create media folder " + this.dir, e);
		}
	}

	public Path dir() {
		return dir;
	}

	/** Stores a picture and returns its public URL. */
	public String storeImage(MultipartFile file) {
		if (file == null || file.isEmpty()) {
			throw new BadRequestException("The file is empty");
		}
		String ext = extension(file.getOriginalFilename());
		String contentType = file.getContentType() == null ? "" : file.getContentType();
		if (!IMAGE_EXTENSIONS.contains(ext)
				|| !(contentType.startsWith("image/") || contentType.equals("application/octet-stream"))) {
			throw new BadRequestException("Only pictures (jpg, png, webp, gif) are accepted");
		}
		try (InputStream in = file.getInputStream()) {
			return store(in, ext);
		} catch (IOException e) {
			throw new UncheckedIOException(e);
		}
	}

	public String store(InputStream in, String ext) {
		String name = UUID.randomUUID() + "." + ext;
		try {
			Files.copy(in, dir.resolve(name), StandardCopyOption.REPLACE_EXISTING);
		} catch (IOException e) {
			throw new UncheckedIOException(e);
		}
		return "/media/" + name;
	}

	/** Removes a file we stored; ignores URLs that are not ours. */
	public void delete(String url) {
		if (url == null || !url.startsWith("/media/")) {
			return;
		}
		Path file = dir.resolve(url.substring("/media/".length())).normalize();
		if (!file.startsWith(dir)) {
			return;
		}
		try {
			Files.deleteIfExists(file);
		} catch (IOException ignored) {
			// a leftover file is harmless
		}
	}

	private static String extension(String filename) {
		if (filename == null || !filename.contains(".")) {
			return "";
		}
		return filename.substring(filename.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
	}
}
