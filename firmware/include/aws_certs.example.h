#pragma once
// Copy to aws_certs.h (ignored). Use the ESP32 thing's certificate, not the app's.
// IoT console > Security > Certificates; private keys are downloaded at creation.
constexpr char AWS_ROOT_CA[] = "";      // Amazon Root CA 1 PEM from Amazon Trust Services.
constexpr char AWS_DEVICE_CERT[] = "";  // Device certificate PEM, including headers.
constexpr char AWS_PRIVATE_KEY[] = "";  // Private key PEM. Use R"PEM(...contents...)PEM".
