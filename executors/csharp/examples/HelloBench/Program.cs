// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Angel Laforga Olabarria (ANLACO)

// The whole entry point. `AnvilSteps.Register` is written by the generator from
// the signatures in this project — there is no list of steps to keep up to date.
return await Anvil.Step.StepHost
    .RunAsync(args, Anvil.Step.Generated.AnvilSteps.Register)
    .ConfigureAwait(false);
