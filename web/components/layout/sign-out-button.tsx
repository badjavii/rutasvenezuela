/**
 * @file sign-out-button.tsx
 * @author Sebastián Armas
 * @brief Botón para cerrar la sesión de este dispositivo.
 */
import { signOut } from "@/server/actions/auth";

export function SignOutButton() {
  return (
    <form action={signOut}>
      <button type="submit" className="text-[12.5px] font-medium text-muted hover:text-ink hover:underline">
        Cerrar sesión
      </button>
    </form>
  );
}
