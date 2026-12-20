#pragma once

#include <QString>
#include <optional>

namespace Finly {

class SecretStore
{
public:
    static bool isSupported();
    static bool storeSecret(const QString &keyName, const QString &secret);
    static std::optional<QString> lookupSecret(const QString &keyName);
    static bool deleteSecret(const QString &keyName);

    // Testing helpers so unit tests never touch the host desktop keyring
    static void setDisabledForTesting(bool disabled);
    static void setInMemoryBackendForTesting(bool enabled);
    static void clearInMemoryBackendForTesting();
};

} // namespace Finly
