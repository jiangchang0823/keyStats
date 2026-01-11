from fastapi import APIRouter

from app.api.v1 import users, stats, leaderboard, timeseries

api_router = APIRouter()

api_router.include_router(users.router, prefix="/users", tags=["users"])
api_router.include_router(stats.router, prefix="/stats", tags=["stats"])
api_router.include_router(leaderboard.router, prefix="/leaderboard", tags=["leaderboard"])
api_router.include_router(timeseries.router, prefix="/timeseries", tags=["timeseries"])
