export interface SchoolAtAddress {
  address: string;
  schoolName: string;
}

export interface AddressCheck {
  address: string;
  available: boolean;
  /** Why it is not available (format, reserved or taken). */
  message?: string;
  /** Free letters-only alternatives. */
  suggestions: string[];
}

export interface AddressCheckInput {
  address: string;
  schoolName?: string;
  city?: string;
}
