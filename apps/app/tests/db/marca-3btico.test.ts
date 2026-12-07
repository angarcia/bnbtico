import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { serviceClient, signIn, sql, TEST_PHONES } from "./local";

describe("marca 3btico · cuentas y trabajos existentes", () => {
  it("migra un trabajo desactivado mediante la API de cron y conserva su configuración", () => {
    const migration = readFileSync(new URL("../../../../supabase/migrations/20261207042850_marca_3btico.sql", import.meta.url), "utf8");
    // Todo se revierte, incluida la preparación del escenario. No cambia trabajos reales de la base local.
    const jobs: unknown = JSON.parse(sql(`begin;
      do $setup$
      declare job record;
      begin
        for job in select jobid from cron.job where jobname in ('3btico-reabrir-casas', '3bstays-reabrir-casas') loop
          perform cron.unschedule(job.jobid);
        end loop;
        perform cron.schedule_in_database('3bstays-reabrir-casas', '12 6 * * *',
          'select public.reopen_due_listings()', current_database(), null, false);
      end $setup$;
      ${migration}
      select coalesce(json_agg(j), '[]'::json) from (
        select jobname, schedule, command, database = current_database() as same_database,
          username = current_user as same_user, active
        from cron.job where jobname in ('3btico-reabrir-casas', '3bstays-reabrir-casas')
      ) j;
      rollback;`));
    expect(jobs).toEqual([{
      jobname: "3btico-reabrir-casas", schedule: "12 6 * * *", command: "select public.reopen_due_listings()",
      same_database: true, same_user: true, active: false,
    }]);
  });

  it("mantiene un solo trabajo diario de cada clase con su horario y comando", () => {
    const jobs: unknown = JSON.parse(sql(`select coalesce(json_agg(j order by jobname), '[]'::json) from (
      select jobname, schedule, command from cron.job
      where jobname in ('3bstays-reabrir-casas', '3bstays-suscripciones', '3btico-reabrir-casas', '3btico-suscripciones')
    ) j`));
    expect(jobs).toEqual([
      { jobname: "3btico-reabrir-casas", schedule: "0 6 * * *", command: "select public.reopen_due_listings()" },
      { jobname: "3btico-suscripciones", schedule: "5 6 * * *", command: "select public.run_subscription_day()" },
    ]);
  });

  it("seed_admin usa el correo técnico nuevo en la misma cuenta, sin crear otra", async () => {
    const admin = await signIn("admin");
    const before = await admin.auth.getUser();
    expect(before.error).toBeNull();
    const result = await serviceClient().rpc("seed_admin", { p_phone: TEST_PHONES.admin });
    expect(result.error).toBeNull();
    const after = await admin.auth.getUser();
    expect(after.error).toBeNull();
    expect(after.data.user?.id).toBe(before.data.user?.id);
    expect(after.data.user?.email).toBe("50688990001@admin.3btico.invalid");
  });
});
