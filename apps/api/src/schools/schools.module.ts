import { Module } from '@nestjs/common';
import { AdminSchoolsController } from './admin-schools.controller.js';
import { AdminSchoolsService } from './admin-schools.service.js';
import { ActiveSchoolGuard } from './guards/active-school.guard.js';
import { SchoolAddressService } from './school-address.service.js';
import { SchoolDirectoryController } from './school-directory.controller.js';
import { SchoolPortalController } from './school-portal.controller.js';
import { SchoolPortalService } from './school-portal.service.js';
import { SchoolRegistrationService } from './school-registration.service.js';

/**
 * Schools feature: registration and web addresses, the Super Admin onboarding workflow, and the school's own
 * status/dashboard.
 */
@Module({
  controllers: [AdminSchoolsController, SchoolPortalController, SchoolDirectoryController],
  providers: [AdminSchoolsService, SchoolPortalService, SchoolRegistrationService, SchoolAddressService, ActiveSchoolGuard],
  exports: [SchoolRegistrationService],
})
export class SchoolsModule {}
