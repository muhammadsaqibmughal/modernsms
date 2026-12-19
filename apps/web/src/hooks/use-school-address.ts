"use client";

import { useMutation, useQuery } from "@tanstack/react-query";
import { useSyncExternalStore } from "react";
import { queryKeys } from "@/config/query-keys";
import { schoolDirectoryService } from "@/services/school-directory.service";
import { addressFromHost, ADDRESS_PATTERN, schoolUrl } from "@/utils/school-address";
import { useDebouncedValue } from "./use-debounced-value";

const noSubscribe = () => () => {};

/** The school address this page is opened on ("" on the main site); null while rendering on the server. */
export function useSiteAddress(): string | null {
  return useSyncExternalStore(
    noSubscribe,
    () => addressFromHost(window.location.host) ?? "",
    () => null,
  );
}

/** The school at `address` (its public name), or an error (404) if no school uses it. */
export function useSchoolAtAddress(address: string | null) {
  return useQuery({
    queryKey: queryKeys.address.school(address ?? ""),
    queryFn: () => schoolDirectoryService.find(address!),
    enabled: !!address,
    staleTime: 5 * 60_000,
  });
}

/** Live availability of an address while it is being typed (checked once typing pauses). */
export function useAddressCheck(address: string, schoolName: string, city: string) {
  // debounce a string (a new object each render would never settle)
  const key = useDebouncedValue(JSON.stringify([address, schoolName.trim(), city.trim()]), 400);
  const [dAddress, dSchoolName, dCity] = JSON.parse(key) as [string, string, string];
  const check = useQuery({
    queryKey: queryKeys.address.check(dAddress, dSchoolName, dCity),
    queryFn: () => schoolDirectoryService.checkAddress({ address: dAddress, schoolName: dSchoolName, city: dCity }),
    enabled: ADDRESS_PATTERN.test(dAddress),
    staleTime: 10_000,
  });
  // the result only counts for what is in the field now
  const current = check.data?.address === address ? check.data : undefined;
  return { result: current, isChecking: ADDRESS_PATTERN.test(address) && (address !== dAddress || check.isFetching) };
}

/** "Enter your school's address": looks the school up, then goes to its sign-in page. */
export function useGoToSchool() {
  return useMutation({
    mutationFn: schoolDirectoryService.find,
    onSuccess: (school) => window.location.assign(schoolUrl(school.address)),
  });
}
