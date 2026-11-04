function ber = calculate_ber(transmittedBits, receivedBits)
    errors = sum(transmittedBits ~= receivedBits);
    ber = errors / length(transmittedBits);
end