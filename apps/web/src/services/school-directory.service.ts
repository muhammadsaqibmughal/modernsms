import type { AddressCheck, AddressCheckInput, SchoolAtAddress } from "@/types/school-address";
import { http } from "./http-client";

/** Public lookups of school web addresses (no session needed). */
export const schoolDirectoryService = {
  /** Is the address free to register? If not, why, plus suggestions. */
  checkAddress: ({ address, schoolName, city }: AddressCheckInput) => {
    const query = new URLSearchParams({ address });
    if (schoolName) query.set("schoolName", schoolName);
    if (city) query.set("city", city);
    return http.get<AddressCheck>(`/public/schools/address-check?${query}`);
  },
  /** The school at an address; 404 if none. */
  find: (address: string) => http.get<SchoolAtAddress>(`/public/schools/${encodeURIComponent(address)}`),
};
