FROM ubuntu:22.04 AS build

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    unzip \
    git \
    xz-utils \
    zip \
    libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*

# Install Flutter
RUN git clone https://github.com/flutter/flutter.git /usr/local/flutter
ENV PATH="$PATH:/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin"

# Configure Flutter
RUN flutter channel stable
RUN flutter upgrade
RUN flutter config --enable-web

WORKDIR /app

# Copy ONLY necessary Flutter files
COPY pubspec.yaml ./
COPY lib/ ./lib/
COPY web/ ./web/
COPY assets/ ./assets/

# Install dependencies and build
RUN flutter pub get
RUN flutter build web --release

FROM nginx:alpine
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]