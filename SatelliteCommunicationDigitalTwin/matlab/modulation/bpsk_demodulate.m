function bits = bpsk_demodulate(received)
    bits = received >= 0;
    bits = double(bits);
end