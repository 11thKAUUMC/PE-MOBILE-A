import { HttpStatus } from '@nestjs/common';
import { Test, type TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import { Favorite } from '../entity/favorite.entity';
import { Member } from '../entity/member.entity';
import { FavoriteService } from './favorite.service';

describe('FavoriteService', () => {
  const member = Object.assign(new Member(), { memberId: 1 });
  const movieId = 550;
  const createdAt = new Date('2026-11-21T00:00:00.000Z');
  const candidate = { member, movieId };
  const favorites = {
    existsBy: jest.fn(),
    create: jest.fn(),
    save: jest.fn(),
  };
  const members = { findOneBy: jest.fn() };
  let module: TestingModule;
  let service: FavoriteService;

  beforeAll(async () => {
    module = await Test.createTestingModule({
      providers: [
        FavoriteService,
        { provide: getRepositoryToken(Favorite), useValue: favorites },
        { provide: getRepositoryToken(Member), useValue: members },
      ],
    }).compile();
    service = module.get(FavoriteService);
  });

  beforeEach(() => {
    jest.resetAllMocks();
    members.findOneBy.mockResolvedValue(member);
    favorites.create.mockReturnValue(candidate);
    favorites.save.mockResolvedValue({ favoriteId: 7, movieId, createdAt });
  });

  afterAll(async () => {
    await module?.close();
  });

  it('즐겨찾기하지 않은 영화는 저장하고 영화 ID를 반환한다', async () => {
    favorites.existsBy.mockResolvedValue(false);

    const result = await service.create(member.memberId, movieId);

    expect(result).toEqual({ favoriteId: 7, movieId, createdAt });
    expect(favorites.existsBy).toHaveBeenCalledWith({
      member: { memberId: member.memberId },
      movieId,
    });
    expect(favorites.save).toHaveBeenCalledTimes(1);
    expect(favorites.save).toHaveBeenCalledWith(candidate);
  });

  it('이미 즐겨찾기한 영화는 FAVORITE409_1을 반환하고 저장하지 않는다', async () => {
    favorites.existsBy.mockResolvedValue(true);

    await expect(
      service.create(member.memberId, movieId),
    ).rejects.toMatchObject({
      status: HttpStatus.CONFLICT,
      code: 'FAVORITE409_1',
    });
    expect(favorites.save).not.toHaveBeenCalled();
  });
});
