import { Body, Controller, Get, HttpCode, Param, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBody, ApiCookieAuth, ApiQuery, ApiTags } from '@nestjs/swagger';
import { SESSION } from '../auth/auth.constants.js';
import type { AdminPrincipal } from '../auth/auth.types.js';
import { CurrentUser } from '../auth/decorators/current-user.decorator.js';
import { AdminAuthGuard } from '../auth/guards/admin-auth.guard.js';
import { AdminSchoolsService } from './admin-schools.service.js';
import { ListSchoolsQueryDto } from './dto/list-schools-query.dto.js';
import { SchoolActionBodyDto, SchoolActionParamsDto, SchoolIdParamsDto } from './dto/school-action.dto.js';
import { SCHOOL_ACTIONS, SCHOOL_STATUSES } from './school-status.js';

/** Super Admin only (admin app). Every request re-checks the caller is an active Super Admin. */
@ApiTags('admin: schools')
@ApiCookieAuth(SESSION.admin.cookie)
@Controller('admin/schools')
@UseGuards(AdminAuthGuard)
export class AdminSchoolsController {
  constructor(private readonly schools: AdminSchoolsService) {}

  @Get('summary')
  summary() {
    return this.schools.summary();
  }

  @Get()
  @ApiQuery({ name: 'status', required: false, enum: [...SCHOOL_STATUSES, 'all'] })
  @ApiQuery({ name: 'search', required: false })
  list(@Query() query: ListSchoolsQueryDto) {
    return this.schools.list(query.status, query.search);
  }

  @Get(':id')
  get(@Param() params: SchoolIdParamsDto) {
    return this.schools.get(params.id);
  }

  /** :action is one of approve | reject | activate | deactivate. */
  @Post(':id/:action')
  @HttpCode(200)
  @ApiBody({ required: false, schema: SchoolActionBodyDto.jsonSchema, description: `Actions: ${SCHOOL_ACTIONS.join(', ')}` })
  changeStatus(
    @Param() params: SchoolActionParamsDto,
    @Body() body: SchoolActionBodyDto,
    @CurrentUser() admin: AdminPrincipal,
  ) {
    return this.schools.changeStatus(params.id, params.action, admin.id, body.reason);
  }
}
