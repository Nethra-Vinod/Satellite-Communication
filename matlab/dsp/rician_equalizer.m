% rician_equalizer.m
% SatLink-DT — Backward-compatible wrapper. Delegates to zf_equalizer.m.
% New code should call zf_equalizer() or mmse_equalizer() directly.
function equalizedSignal = rician_equalizer(receivedSignal, h)
    equalizedSignal = zf_equalizer(receivedSignal, h);
end