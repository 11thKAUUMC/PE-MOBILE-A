import { HttpStatus } from '@nestjs/common';
import { Test, type TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import { Member } from '../entity/member.entity';
import { Rating } from '../entity/rating.entity';
import { RatingService } from './rating.service';

describe('RatingService', () => {
  const member = Object.assign(new Member(), { memberId: 1 });
  const ratings = {
    existsBy: jest.fn(),
    findOne: jest.fn(),
    save: jest.fn(),
    update: jest.fn(),
  };
  const members = { findOneBy: jest.fn() };
  let module: TestingModule;
  let service: RatingService;

  beforeAll(async () => {
    module = await Test.createTestingModule({
      providers: [
        RatingService,
        { provide: getRepositoryToken(Rating), useValue: ratings },
        { provide: getRepositoryToken(Member), useValue: members },
      ],
    }).compile();
    service = module.get(RatingService);
  });

  beforeEach(() => {
    jest.resetAllMocks();
  });

  afterAll(async () => {
    await module?.close();
  });

  it('같은 영화에 평점을 이미 남겼으면 RATING409_1을 반환하고 저장하지 않는다', async () => {
    members.findOneBy.mockResolvedValue(member);
    ratings.existsBy.mockResolvedValue(true);

    await expect(
      service.create(member.memberId, { movieId: 550, score: 5 }),
    ).rejects.toMatchObject({
      status: HttpStatus.CONFLICT,
      code: 'RATING409_1',
    });
    expect(ratings.save).not.toHaveBeenCalled();
  });

  it('다른 회원의 평점을 수정하면 RATING403_1을 반환하고 수정하지 않는다', async () => {
    ratings.findOne.mockResolvedValue({ ratingId: 7, member });

    await expect(service.update(2, 7, { score: 4 })).rejects.toMatchObject({
      status: HttpStatus.FORBIDDEN,
      code: 'RATING403_1',
    });
    expect(ratings.update).not.toHaveBeenCalled();
  });
});
