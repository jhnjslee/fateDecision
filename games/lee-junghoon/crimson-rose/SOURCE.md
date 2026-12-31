# 붉은장미해적단 소스

[myFirstWebGame의 02724c2](https://github.com/jhnjslee/myFirstWebGame/commit/02724c2bfe5aef60b60c285a2939366926c8a1f6)에서 추적 중인 파일을 [web-source](web-source/)에 복사했다. 재개발은 이 폴더에서 시작한다. 원본의 Git 이력은 링크에서 확인할 수 있다.

- [실행과 조작](web-source/README.md), [개발 지침](web-source/AGENTS.md), [게임 기획](web-source/docs/game-design.md), [에셋 출처](web-source/docs/game-assets.md)
- 웹 소스 폴더에서 `npm ci`, `npm run dev`로 실행한다. 검증은 `npm run build`와 `node --test tests/*.test.mjs`를 사용한다.
- 이 폴더는 독립 Vite 프로젝트다. Godot의 임포트와 내보내기에서 제외한다. GitHub Pages 워크플로는 Godot 라이브러리와 웹게임을 함께 배포한다. 라이브러리에서 열거나 [공개 플레이 페이지](https://jhnjslee.github.io/fateDecision/web-games/crimson-rose/)로 직접 들어갈 수 있다. 이전 Cloudflare 주소의 저장은 해당 브라우저 출처에 남는다.
- 원본 저장소의 미커밋 변경, Git 메타데이터, 설치한 의존성, 로컬 빌드는 복사 범위에 포함하지 않았다.
